import Toybox.Activity;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

class zzDashboardPlusView extends WatchUi.DataField {

    // 화면 폭 : 480(1050·1060) / 420(550·850) / 282(1040) / 246(540·840)
    enum {
        _edge1050,
        _edge850,
        _edge1040,
        _edge840
    }

    enum {
        _singleField,
        _doubleField,
        _quadrupleField,
        _halfField,
        _fullField
    }

    enum {
        _none           = 0,
        _speed          = 1,
        _speedAvg       = 2,
        _speedAbs       = 3,
        _speedLap       = 4,

        _speedMax       = 5,
        _speedPower3s   = 6,
        _power3s        = 7,
        _power3sAvg     = 8,
        _power3sLap     = 9,

        _power3sNP      = 10,
        _power3sIF      = 11,
        _cadence        = 12,
        _cadenceAvg     = 13,
        _cadenceLap     = 14,
        
        _cadenceMax     = 15,
        _cadenceHeartrate   = 16,
        _heartrate      = 17,
        _heartrateAvg   = 18,
        _heartrateLap   = 19,
        
        _heartrateMax   = 20,
        _elapsedTime    = 21,
        _timerTime      = 22,
        _remainTime     = 23,
        _etaTime        = 24,

        _clockTime      = 25,
        _elapsedDistance = 26,
        _goalDistance   = 27,
        _nextDistance   = 28,
        _bufferTime     = 29,

        _gears          = 30,
        _gearsCombo     = 31,
        _altitude       = 32,
        _grade          = 33,
        _totalAscent    = 34,

        _remainAscent   = 35,
        _ascentDifference = 36
    }

    enum {
        _Wind,
        _HRZ,
        _PWZ,
        _Grade,
        _Heartrate
    }

    enum {
        _singleData,
        _dualData
    }

    // 배경색: 0 기기 화면색에 맞춤 / 1 검정·흰색 그대로 / 2 투명
    enum { BG_AUTO, BG_PLAIN, BG_CLEAR }

    hidden var gEdgeModel = _edge1040;
    hidden var gFieldMode = _singleField;
    hidden var mBgMode = BG_AUTO;
    // 기기 야간 모드. 배경이 투명일 때 밝기를 정하는 데 쓴다
    hidden var mNightMode = false;

    hidden var mUpperMode = 0;
    hidden var mLowerMode = 0;
    hidden var mShowExtraData = false;
    hidden var mExtraData = null;
    hidden var mShowHeartZoneBar = false;
    hidden var mShowPowerZoneBar = false;

    hidden var dUpperData = null;
    hidden var dLowerData = null;
    hidden var dExtraData = null;

    hidden var lapCount = 0;
    hidden var lapCadCount = 0;             // 0 rpm 을 뺀 케이던스 표본 수
    hidden var lapHrCount = 0;              // 0 bpm 을 뺀 심박 표본 수
    hidden var lapSpeed = null;
    hidden var lapPower = null;
    hidden var lapCadence = null;
    hidden var lapHeartrate = null;
    hidden var lapTime = null;
    hidden var lapDistance = null;

    hidden var calcNP = false;
    hidden var arrPower = null;
    hidden var npArrPower = null;
    hidden var lastNpPower = null;
    hidden var npCount = null;

    hidden var grade = null;
    hidden var calcGrade = false;
    hidden var _filter = null;
    hidden var _newAlt = null;
    hidden var _oldAlt = null;
    hidden var _init = null;
    hidden var _seed = null;                 // 재출발 직후 : 첫 경사도로 필터를 채울지
    hidden var _div_i = null;
    hidden var _way =null;
    const _div = 3;

    hidden var metric = true;

    hidden var FTP = null;
    hidden var currentZone = null;
    hidden var Z_decimal = null;
    hidden var zThreshold = null;
    hidden var timerState = false;
    hidden var mTitleOn = true;             // 이번 그리기에서 타이틀을 보이는지 (주행 중에는 숨긴다)
    hidden var mFontSmall = null;           // 값 폰트. onLayout 에서 한 번만 올린다
    hidden var mFontBig = null;             // 타이틀을 숨겼을 때 쓰는 큰 값 폰트
    hidden var mCanBig = false;             // 칸이 큰 폰트를 담을 만큼 높은지
    hidden var mBigWanted = false;          // 이번 그리기에서 큰 폰트를 쓰려는지
    hidden var _heading = 0.0;              // 진행/나침반 방향 (도). 값이 없으면 마지막 값 유지

    // 남은거리 (zzJourneyPlus 와 같은 방식)
    const OFF_M = 50.0;                     // 코스에서 이만큼 벗어나면 이탈 후보
    const OFF_SEC = 5;                      // 그 상태가 이만큼 이어져야 진짜 이탈 (교차로, GPS 흔들림 무시)
    hidden var mRemain = null;              // 남은거리 (m). compute() 에서 1초에 한 번 계산
    hidden var _offSec = 0;
    hidden var _lastRem = -1.0;             // 마지막으로 받은 코스 남은거리
    hidden var _lastRemAt = 0.0;            // 그때의 주행거리
    hidden var _avgMps = 0.0;               // 휴식 포함 평균속도 (주행거리 / 경과시간)
    hidden var mProgress = 0.0;             // 진행거리 (코스 기준, 우회거리 제외)
    hidden var mElapsedSec = 0;             // 경과시간 (초)
    hidden var _courseTotal = 0.0;          // 코스 전체 길이
    hidden var limitMps = 0.0;              // 컷오프 속도 (m/s). 0 이면 여유시간 사용 안 함
    hidden var goalMeter = 0.0;             // 목표 거리 (m). 코스가 없을 때 남은거리 계산용

    function initialize() {

        DataField.initialize();
        init_variables();

    }

    function init_variables() {

        dUpperData = null;
        dLowerData = null;

        lapCount = 0;
        lapCadCount = 0;
        lapHrCount = 0;
        lapSpeed = null;
        lapPower = null;
        lapCadence = null;
        lapHeartrate = null;
        lapTime = null;
        lapDistance = null;

        calcNP = false;
        arrPower = null;
        npArrPower = null;
        lastNpPower = null;
        npCount = 0;

        grade = null;
        calcGrade = false;
        _filter = null;
        _newAlt = null;
        _oldAlt = null;
        _init = null;
        _seed = null;
        _div_i = null;
        _way =null;

        metric = true;
        _heading = 0.0;

        mRemain = null;
        _offSec = 0;
        _lastRem = -1.0;
        _lastRemAt = 0.0;
        _avgMps = 0.0;
        mProgress = 0.0;
        mElapsedSec = 0;
        _courseTotal = 0.0;

        currentZone = null;
        Z_decimal = null;
        zThreshold = null;

        var bm = Application.Properties.getValue("bgMode");
        // 2(투명)로 저장해 둔 기기는 0(자동)으로 읽는다 - 안 칠하면 앞 화면 글자가 남는다
        mBgMode = (bm instanceof Number && bm == BG_PLAIN) ? BG_PLAIN : BG_AUTO;
        readNightMode();
        mShowExtraData = Application.Properties.getValue("showExtraData");
        mShowHeartZoneBar = Application.Properties.getValue("showHeartZoneBar");
        mShowPowerZoneBar = Application.Properties.getValue("showPowerZoneBar");
        if (mShowHeartZoneBar) {
            currentZone = 0;
            Z_decimal = 0.0f;
            zThreshold = init_HRZ();
            Application.Properties.setValue("showPowerZoneBar", false);
        } else if (mShowPowerZoneBar) {
            currentZone = 0;
            Z_decimal = 0.0f;
            zThreshold = init_PWZ();
            Application.Properties.setValue("showHeartZoneBar", false);
        }
        if (mShowExtraData) {
            mExtraData = Application.Properties.getValue("extraData");
            dExtraData = ["", null];        // [표시 문자, 값] 순서 (예전에는 뒤바뀌어 있었음)
            switch (mExtraData) {
                case _HRZ:
                    currentZone = 0;
                    Z_decimal = 0.0f;
                    zThreshold = init_HRZ();
                    break;
                case _PWZ:
                    currentZone = 0;
                    Z_decimal = 0.0f;
                    zThreshold = init_PWZ();
                    break;
                default:
            }
        }

        mUpperMode = Application.Properties.getValue("upperData");
        mLowerMode = Application.Properties.getValue("lowerData");
        switch (mUpperMode) {
            case _power3sNP:
                calcNP = true;
                break;
            case _power3sIF:
                calcNP = true;
                FTP = Application.Properties.getValue("FTP");
                if (FTP == null || FTP == 0) { FTP = 200; }   // 설정이 비어 있을 때 대비
                break;
            case _grade:
                calcGrade = true;
                break;
            default:
        }
        switch (mLowerMode) {
            case _power3sNP:
                calcNP = true;
                break;
            case _power3sIF:
                calcNP = true;
                FTP = Application.Properties.getValue("FTP");
                if (FTP == null || FTP == 0) { FTP = 200; }   // 설정이 비어 있을 때 대비
                break;
            case _grade:
                calcGrade = true;
                break;
            default:
        }
        if (mExtraData == _Grade) {
            calcGrade = true;
        }
        
        var settings = System.getDeviceSettings();
		if (settings.distanceUnits == System.UNIT_METRIC) {
            metric = true;
        } else {
            metric = false;
        }

        // 여유시간(BUF) 용 : 컷오프 속도와 목표 거리 (zzJourneyPlus 와 같은 설정)
        limitMps = 0.0;
        var ls = Application.Properties.getValue("limitSpeed");
        if (ls != null && ls > 0) {
            limitMps = metric ? ls / 3.6 : ls / 2.23694;
        }
        goalMeter = 0.0;
        var gd = Application.Properties.getValue("goadDistance");
        if (gd != null && gd > 0) {
            goalMeter = metric ? gd * 1000.0 : gd * 1609.344;
        }


        if (calcGrade) {
            grade = ["0.0", 0.0f];
            init_grade();    
        }

    }

    function init_grade() {
        
        _filter = null;
        _newAlt = 0.0f;
        _oldAlt = 0.0f;
        _init = true;
        _seed = true;
        _div_i = 0;
        _way = 0.0f;
        filterInit();
        grade = ["-.-", 0.0f];

    }

    // 기기 야간 모드 읽기 (API 4.1.2 이상에서만 값이 있다)
    function readNightMode() {
        var ds = System.getDeviceSettings();
        mNightMode = (ds has :isNightModeEnabled) ? (ds.isNightModeEnabled == true) : false;
    }

    // 심박존·파워존 계산기준 (calcTypeHZ / calcTypePZ). 값 하나로 정한다
    //   심박: 0 기본 1 Joe Friel 2 Andrew Coggan 3 USA Cycling 4 British Cycling 5 Strava 6 Garmin
    //   파워: 0 Coggan 1 Stages
    //   공통: 7 수동 입력 (아래 Zone 값) / 8 기기 사용자 프로필
    const CALC_MANUAL  = 7;
    const CALC_PROFILE = 8;

    const HRZ_KEYS = ["hrZone1minValue", "hrZone1maxValue", "hrZone2maxValue",
                      "hrZone3maxValue", "hrZone4maxValue", "hrZone5maxValue"];
    const PWZ_KEYS = ["Zone1maxValue", "Zone2maxValue", "Zone3maxValue",
                      "Zone4maxValue", "Zone5maxValue", "Zone6maxValue"];

    // 계산기준(또는 최대심박·FTP)이 바뀌었는지 본다. 바뀌었으면 새 기준을 저장하고 true
    function basisChanged(key, sig) {
        var was = null;
        try {
            was = Application.Storage.getValue(key);
        } catch (ex) {
        }
        if (was instanceof Lang.Array && was.size() == 2
                && was[0] == sig[0] && was[1] == sig[1]) {
            return false;
        }
        try {
            Application.Storage.setValue(key, sig);
        } catch (ex) {
        }
        return true;
    }

    // 지금 쓰는 존을 설정의 Zone 값에 적어 둔다. 설정 화면에서 숫자로 볼 수 있고,
    // 수동 입력으로 바꾸면 그 값에서 시작한다. 값이 다를 때만 쓴다
    function recordZones(keys, b) {
        try {
            for (var i = 0; i < 6; i++) {
                if (b[i] == null) { return; }
                var v = b[i].toNumber();
                if (Application.Properties.getValue(keys[i]) != v) {
                    Application.Properties.setValue(keys[i], v);
                }
            }
        } catch (ex) {
        }
    }

    // 6개, 모두 양수, 오름차순일 때만 쓸 수 있는 값으로 본다
    function zonesValid(b) {
        if (b == null || !(b instanceof Lang.Array) || b.size() < 6) {
            return false;
        }
        for (var i = 0; i < 6; i++) {
            if (b[i] == null || b[i] <= 0) {
                return false;
            }
            if (i > 0 && b[i] <= b[i - 1]) {
                return false;
            }
        }
        return true;
    }

    function numProp(key, def) {
        var v = Application.Properties.getValue(key);
        return (v instanceof Number) ? v : def;
    }

    // 심박존 경계 6개 [Z1최소, Z1최대 ... Z5최대]
    function init_HRZ() {

        zThreshold = [0, 0, 0, 0, 0, 0];
        var t = numProp("calcTypeHZ", 0);
        if (t < 0 || t > CALC_PROFILE) { t = 0; }

        if (t == CALC_MANUAL) {
            for (var i = 0; i < 6; i++) {
                zThreshold[i] = Application.Properties.getValue(HRZ_KEYS[i]);
            }
            basisChanged("dzHR", [-2, 0]);
            if (zonesValid(zThreshold)) {
                return zThreshold;
            }
            t = CALC_PROFILE;       // 수동 값이 뒤죽박죽이면 기기 프로필로
        }

        if (t == CALC_PROFILE) {
            basisChanged("dzHR", [-1, 0]);
            var z = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_BIKING);
            if (zonesValid(z)) {
                recordZones(HRZ_KEYS, z);   // 프로필은 가민 앱에서 바뀔 수 있다
                return z;
            }
            t = 0;
        }

        var maxHR = numProp("maxHeartRate", 180);
        if (maxHR <= 0) { maxHR = 180; }
        var chg = basisChanged("dzHR", [t, maxHR]);
        var m = maxHR.toFloat();
        var pct;
        switch (t) {
        case 1:     // Joe Friel
            pct = [0.65, 0.82, 0.89, 0.94, 1.00, 1.06];
            break;
        case 2:     // Andrew Coggan
            pct = [0.50, 0.69, 0.84, 0.95, 1.06, 1.10];
            break;
        case 3:     // USA Cycling
            pct = [0.50, 0.66, 0.73, 0.84, 0.91, 1.10];
            break;
        case 4:     // British Cycling
            pct = [0.50, 0.65, 0.75, 0.82, 0.89, 0.94];
            break;
        case 5:     // Strava
            pct = [0.50, 0.59, 0.78, 0.875, 0.97, 1.10];
            break;
        case 6:     // Garmin
            pct = [0.50, 0.60, 0.70, 0.80, 0.90, 1.00];
            break;
        default:    // 기본
            pct = [0.65, 0.80, 0.89, 0.95, 1.00, 1.07];
            break;
        }
        for (var i = 0; i < 6; i++) {
            zThreshold[i] = Math.floor(m * pct[i]);
        }
        if (chg) {
            recordZones(HRZ_KEYS, zThreshold);
        }
        return zThreshold;
    }

    // 파워존 경계 6개 [Z1최대 ... Z6최대]
    function init_PWZ() {

        zThreshold = [0, 0, 0, 0, 0, 0, 0];
        FTP = numProp("FTP", 200);
        if (FTP <= 0) { FTP = 200; }
        var t = numProp("calcTypePZ", 0);
        if (t > 1 && t != CALC_MANUAL && t != CALC_PROFILE) { t = 0; }

        if (t == CALC_MANUAL) {
            for (var i = 0; i < 6; i++) {
                zThreshold[i] = Application.Properties.getValue(PWZ_KEYS[i]);
            }
            basisChanged("dzPW", [-2, 0]);
            if (zonesValid(zThreshold)) {
                return zThreshold;
            }
            t = CALC_PROFILE;
        }

        if (t == CALC_PROFILE) {
            basisChanged("dzPW", [-1, 0]);
            var z = profilePowerZones();
            if (zonesValid(z)) {
                recordZones(PWZ_KEYS, z);
                return z;
            }
            t = 0;
        }

        var chg = basisChanged("dzPW", [t, FTP]);
        var f = FTP.toFloat();
        var pct = (t == 1) ? [0.59, 0.79, 0.90, 1.04, 1.20, 1.50]    // Stages
                           : [0.55, 0.75, 0.90, 1.05, 1.20, 1.50];   // Coggan
        for (var i = 0; i < 6; i++) {
            zThreshold[i] = Math.floor(f * pct[i]);
        }
        if (chg) {
            recordZones(PWZ_KEYS, zThreshold);
        }
        return zThreshold;
    }

    // 기기 사용자 프로필의 파워존 (자전거 고정). 가민은 존 경계를 여러 개 주므로
    // 맨 앞 하한을 빼고 Z1~Z6 최대 6개를 쓴다
    function profilePowerZones() {
        try {
            if (!(UserProfile has :getPowerZones)) {
                return null;
            }
            var z = UserProfile.getPowerZones(UserProfile.HR_ZONE_SPORT_BIKING);
            if (z == null) {
                return null;
            }
            if (z.size() >= 7) {
                return [z[1], z[2], z[3], z[4], z[5], z[6]];
            }
            if (z.size() == 6) {
                return [z[0], z[1], z[2], z[3], z[4], z[5]];
            }
        } catch (ex) {
        }
        return null;
    }

    function onLayout(dc as Dc) as Void {

        getDeviceModels(dc.getWidth(), dc.getHeight());

        // 값 폰트는 여기서 한 번만 올린다 (예전에는 그릴 때마다 loadResource 를 불렀다)
        mFontSmall = WatchUi.loadResource(Rez.Fonts.mainFont);

        // 주행 중에는 타이틀을 숨기고 값을 크게 쓴다. 큰 폰트가 칸에 들어갈 때만.
        // 한 칸에 값이 위아래로 둘이라 칸 높이의 절반이 한 줄 높이보다 커야 한다.
        mFontBig = WatchUi.loadResource(Rez.Fonts.bigFont);
        mCanBig = (dc.getHeight() >= Graphics.getFontHeight(mFontBig) * 2);
        if (!mCanBig) { mFontBig = null; }      // 안 쓰면 메모리에서 내린다

        switch (gFieldMode) {
            case _singleField:
                View.setLayout(Rez.Layouts.singleLayout(dc));
                break;
            case _doubleField:
                View.setLayout(Rez.Layouts.doubleLayout(dc));
                break;
            case _quadrupleField:
                View.setLayout(Rez.Layouts.quadrupleLayout(dc));
                break;
            default:
                View.setLayout(Rez.Layouts.quadrupleLayout(dc));
        }

    }

    // Get the current device model
    function getDeviceModels(width, height) as Void {

        switch (width) {
            // Edge 1050, 1060 (480 x 800)
            case 239: // height : 162,160,159,158
                gEdgeModel = _edge1050;
                gFieldMode = _singleField;
                break;
            case 480: // height : 800, 399, 266,265, 319,318,316, 200,198, 162,160,159,158
                gEdgeModel = _edge1050;
                if (height > 310) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge 550, 850 (420 x 600)
            case 209: // 반쪽 폭
            case 210:
                gEdgeModel = _edge850;
                gFieldMode = _singleField;
                break;
            case 420: // height : 600, 299, 239,238, 199,198, 149,148, 119,118
                gEdgeModel = _edge850;
                if (height > 230) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge 1040, 1040 Solar (282 x 470)
            case 140: // height : 93, 92
                gEdgeModel = _edge1040;
                gFieldMode = _singleField;
                break;
            case 282: // height : 470, 234, 187,186, 155,154, 116,115, 93,92
                gEdgeModel = _edge1040;
                if (height > 180) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge Explore 3, Explore 3 Plus (360 x 640). 420 쪽 배치를 쓴다
            case 179: // 반쪽 폭
            case 180:
                gEdgeModel = _edge850;
                gFieldMode = _singleField;
                break;
            case 360: // height : 640, 319, 212,211, 159,158
                gEdgeModel = _edge850;
                if (height > 248) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge MTB (240 x 320). 246 쪽 배치를 쓴다
            case 119: // 반쪽 폭
            case 120:
                gEdgeModel = _edge840;
                gFieldMode = _singleField;
                break;
            case 240: // height : 320, 159, 106, 79, 66,64,63,62
                gEdgeModel = _edge840;
                if (height > 119) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // Edge 540, 540 Solar, 840, 840 Solar (246 x 322)
            case 122: // height : 66,64,63,62
                gEdgeModel = _edge840;
                gFieldMode = _singleField;
                break;
            case 246: // height : 322, 160, 129,126, 106, 79, 66,64,63,62
                gEdgeModel = _edge840;
                if (height > 120) {
                    gFieldMode = _quadrupleField;
                } else {
                    gFieldMode = _doubleField;
                }
                break;
            // For other devices, use the default layout
            default:
                if (width >= 400) {
                    gEdgeModel = _edge1050;
                } else if (width >= 300) {
                    gEdgeModel = _edge850;
                } else if (width >= 200) {
                    gEdgeModel = _edge1040;
                } else {
                    gEdgeModel = _edge840;
                }
                gFieldMode = _singleField;
                break;
        }

    }

    function compute(info as Activity.Info) as Void {

        var npPower = 0;
        if (calcNP) {
            npPower = computeNpPower(info);
        }
        if (calcGrade) {
            grade = getGrade(info);
        }
        if (mShowHeartZoneBar || mExtraData == _HRZ) {
            computeHeartZone(info);
        }
        if (mShowPowerZoneBar || mExtraData == _PWZ) {
            computePowerZone(info);
        }
        if (mShowExtraData) {
            computeExtraData(info);
        }

        if (info has :timerState) {
            var tval = info.timerState;
            if (tval == 3) {
                timerState = true;
            } else {
                timerState = false;
            }
        } else {
            timerState = false;
        }

        if (timerState) {
            lapCount++;                     // 파워처럼 0 을 포함하는 평균용 (일시정지 중에는 누적 안 함)

            // 케이던스 랩 평균 : 0 rpm(코스팅) 제외 - zzCadencePlus 와 같은 방식
            if (info has :currentCadence) {
                var cadv = info.currentCadence;
                if (cadv != null && cadv > 0) {
                    lapCadCount++;
                    if (lapCadCount == 1) {
                        lapCadence = cadv.toFloat();
                    } else {
                        lapCadence += (cadv - lapCadence) / lapCadCount;
                    }
                }
            }
            // 심박 랩 평균 : 센서가 끊긴 0 bpm 제외
            if (info has :currentHeartRate) {
                var hrv = info.currentHeartRate;
                if (hrv != null && hrv > 0) {
                    lapHrCount++;
                    if (lapHrCount == 1) {
                        lapHeartrate = hrv.toFloat();
                    } else {
                        lapHeartrate += (hrv - lapHeartrate) / lapHrCount;
                    }
                }
            }
        }

        updateJourney(info);

        dUpperData = computeData(info, mUpperMode, npPower);
        dLowerData = computeData(info, mLowerMode, npPower);

    }

    // 남은거리와 평균속도 : zzJourneyPlus 와 같은 방식. compute() 에서 1초에 한 번만 부른다.
    //  1) 코스 안내 중이면 기기 내비 값
    //  2) 코스를 따라가다 이탈하면 마지막 코스 남은거리에서 그 뒤 달린 거리를 빼서 이어감 (값이 튀지 않게)
    //  3) 코스를 한 번도 안 썼으면 null (표시는 "--")
    //  잠깐 벗어난 것(교차로, GPS 흔들림)은 이탈로 보지 않고, 복귀는 바로 인정한다.
    //  평균속도는 휴식을 포함한 값(주행거리 / 경과시간) - 장거리 도착예정이 쉬고 나서 뒤로 밀리지 않게.
    function updateJourney(info) {

        var dist = 0.0f;
        if (info has :elapsedDistance) {
            var dv = info.elapsedDistance;
            if (dv != null) { dist = dv; }
        }
        var elapsed = 0;
        if (info has :elapsedTime) {
            var ev = info.elapsedTime;
            if (ev != null) { elapsed = ev; }
        }
        mElapsedSec = elapsed / 1000;
        _avgMps = 0.0;
        if (elapsed > 60000 && dist > 100.0) {          // 1분 / 100 m 는 지나야 의미가 있다
            _avgMps = dist * 1000.0 / elapsed;
        }

        var dtd = null;
        if (info has :distanceToDestination) { dtd = info.distanceToDestination; }

        var offNow = false;
        if (info has :offCourseDistance) {
            var oc = info.offCourseDistance;
            offNow = (oc != null && oc > OFF_M);
        }
        _offSec = offNow ? _offSec + 1 : 0;

        if (dtd != null && _offSec < OFF_SEC) {         // 코스 위
            if (_courseTotal <= 0.0 && dtd > 0.0) {
                _courseTotal = dist + dtd;              // 코스 전체 길이 (처음 한 번만)
            }
            _lastRem = dtd;
            _lastRemAt = dist;
            mRemain = dtd;
        } else if (_lastRem >= 0.0) {                   // 이탈 : 마지막 값에서 달린 만큼 빼서 이어감
            var r = _lastRem - (dist - _lastRemAt);
            mRemain = (r > 0.0) ? r : 0.0;
        } else if (goalMeter > 0.0) {                   // 코스가 없으면 목표 거리 - 주행거리
            var g = goalMeter - dist;
            mRemain = (g > 0.0) ? g : 0.0;
        } else {
            mRemain = null;
        }

        // 진행거리 : 코스를 따라가는 중이면 코스 기준(우회 거리는 빼고), 아니면 주행거리.
        // 목표 거리는 남은거리에만 쓰고 진행거리에는 섞지 않는다
        // (코스 길이와 달라도 여유시간이 시작부터 마이너스가 되지 않게)
        mProgress = dist;
        if (_courseTotal > 0.0 && mRemain != null) {
            var prog = _courseTotal - mRemain;
            if (prog > dist) { prog = dist; }
            if (prog < 0.0) { prog = 0.0; }
            mProgress = prog;
        }

    }

    function computeHeartZone(info) {

        var val; var HR = 0;
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                HR = val;
            }
        }
        if (HR <= zThreshold[0]) {              // 존 1 아래
            currentZone = 0;
            Z_decimal = 0.0;
            return;
        }
        if (HR > zThreshold[5]) {               // 존 5 위 (예전에는 이전 존이 그대로 남았음)
            currentZone = 5;
            Z_decimal = 1.0;
            return;
        }
        for (var hrz_i=1;hrz_i<6;hrz_i++) {
            if (HR > zThreshold[hrz_i-1] && HR <= zThreshold[hrz_i]) {
                currentZone = hrz_i;
                var minZone = zThreshold[hrz_i-1].toFloat();
                var maxZone = zThreshold[hrz_i].toFloat();
                Z_decimal = (maxZone > minZone) ? (HR.toFloat() - minZone) / (maxZone - minZone) : 0.0;
                return;
            }
        }
        //System.println("HR: " + HR + ", currentZone: " + currentZone + ", Zdecimal: "+ Z_decimal);
    
    }

    function computePowerZone(info) {

        var val; var pwr = 0;
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                pwr = val;
            }
        }

		if (pwr !=null) {
			if (pwr <= zThreshold[0]) {
				currentZone = 1;
				Z_decimal = (zThreshold[0] > 0) ? pwr.toFloat() / zThreshold[0] : 0.0;
				return;
			} else if (pwr > zThreshold[5]) {
				currentZone = 7; 
				Z_decimal = (pwr - zThreshold[5]) / (zThreshold[5] * 2.0);
				if (Z_decimal > 1) { Z_decimal = 1.0; }
				return; 
			}
			
			for (var pwr_i=1;pwr_i<6;pwr_i++) {
				if (pwr > zThreshold[pwr_i-1] && pwr <= zThreshold[pwr_i]) {
					currentZone = pwr_i + 1;
					var minZone = zThreshold[pwr_i-1].toFloat();
					var maxZone = zThreshold[pwr_i].toFloat();
					Z_decimal = (maxZone > minZone) ? (pwr.toFloat() - minZone) / (maxZone - minZone) : 0.0;
					return;
				} 
			}
		}
        //System.println("PWR: " + pwr + ", currentZone: " + currentZone + ", Zdecimal: "+ Z_decimal);

    }

    function computeNpPower(info) {

        var val;
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                return getNpPower(val);
            }
        }
        return 0;

    }

    function computeData(info, mode, npPower) {
    
        var value;
        switch (mode) {
            case _speed:
                value = computeSpeed(info);
                break;
            case _speedAvg:
                value = computeSpeedAvg(info);
                break;
            case _speedAbs:
                value = computeSpeedAbs(info);
                break;
            case _speedLap:
                value = computeSpeedLap(info);
                break;
            case _speedMax:
                value = computeSpeedMax(info);
                break;
            case _speedPower3s:
                value = computeSpeedPower3s(info);
                break;
            case _power3s:
                value = computePower3s(info);
                break;
            case _power3sAvg:
                value = computePower3sAvg(info);
                break;
            case _power3sLap:
                value = computePower3sLap(info);
                break;
            case _power3sNP:
                value = computePower3sNP(info, npPower);
                break;
            case _power3sIF:
                value = computePower3sIF(info, npPower);
                break;
            case _cadence:
                value = computeCadence(info);
                break;
            case _cadenceAvg:
                value = computeCadenceAvg(info);
                break;
            case _cadenceLap:
                value = computeCadenceLap(info);
                break;
            case _cadenceMax:
                value = computeCadenceMax(info);
                break;
            case _cadenceHeartrate:
                value = computeCadenceHeartrate(info);
                break;
            case _heartrate:
                value = computeHeartrate(info);
                break;
            case _heartrateAvg:
                value = computeHeartrateAvg(info);
                break;
            case _heartrateLap:
                value = computeHeartrateLap(info);
                break;
            case _heartrateMax:
                value = computeHeartrateMax(info);
                break;
            case _elapsedTime:
                value = computeElapsedTime(info);
                break;
            case _timerTime:
                value = computeTimerTime(info);
                break;
            case _remainTime:
                value = computeRemainTime(info);
                break;
            case _etaTime:
                value = computeEtaTime(info);
                break;
            case _clockTime:
                value = getClockTime();
                break;
            case _elapsedDistance:
                value = computeElapsedDistance(info);
                break;
            case _goalDistance:
                value = computeGoalDistance(info);
                break;
            case _nextDistance:
                value = computeNextDistance(info);
                break;
            case _bufferTime:
                value = computeBufferTime(info);
                break;
            case _gears:
                value = computeGears(info);
                break;
            case _gearsCombo:
                value = computeGearsCombo(info);
                break;
            case _altitude:
                value = computeAltitude(info);
                break;
            case _grade:
                value = computeGrade(info);
                break;
            case _totalAscent:
                value = computeTotalAscent(info);
                break;
            case _remainAscent:
                value = computeRemainAscent(info);
                break;
            case _ascentDifference:
                value = computeAscentDifference(info);
                break;
            default:
                value = null;
        }

        return value;
    
    }

    function computeExtraData(info) {

        switch (mExtraData) {
            case _Grade:
                dExtraData = getGrade(info);
                break;
            case _Heartrate:
                dExtraData = getHeartrate(info);
                break;
            case _Wind:
                dExtraData = computeWindDegree(info);
                break;
            default:
        }

    }
    
    function computeSpeed(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
/*        System.println(
            "speed: " + data1.format("%.1f") + ", " + 
            "null : " + data2.format("%.1f")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speed_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => numberToSubString(data2),
            :unit2 => unit2
        };

    }

    function computeSpeedAvg(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
        if (info has :averageSpeed) {
            val = info.averageSpeed;
            if (val != null) {
                data2 = metric ? val * 3.6 : val * 2.23694;
                unit2 = metric ? "K" : "M";
            }
        }
/*        System.println(
            "speed: " + data1.format("%.1f") + ", " + 
            "average : " + data2.format("%.1f")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speedAvg_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => numberToSubString(data2),
            :unit2 => unit2
        };

    }

    function computeSpeedAbs(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
        var et = 0.0f; var ed = 0.0f;
        if (info has :elapsedTime) {
            val = info.elapsedTime;
            if (val != null) {
                et = val / 1000.0;
            }
        }
        if (info has :elapsedDistance) {
            val = info.elapsedDistance;
            if (val != null) {
                ed = val;
            }
        }
        if (et > 0) {
            data2 = ed / et;
            data2 *=  metric ? 3.6 : 2.23694;
        }
        unit2 = metric ? "K" : "M";
/*        System.println(
            "speed : " + data1.format("%.1f") + ", " + 
            "et :" + et.format("%d") + ", " +
            "ed :" + ed.format("%d") + ", " +
            "absolute : " + data2.format("%.1f")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speedAbs_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => numberToSubString(data2),
            :unit2 => unit2
        };

    }

    function computeSpeedLap(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
        // Lap 평균 = (랩 시작 이후 거리) / (랩 시작 이후 타이머 시간).
        // zzSpeedPlus 와 같은 방식이고 가민 Lap 평균속도와도 일치한다.
        // (예전에는 매초 순간속도를 평균내서 정지·코스팅이 섞이면 값이 달라졌다)
        unit2 = metric ? "K" : "M";
        data2 = data1;                          // 랩 시작 직후에는 현재 속도
        var ed = info.elapsedDistance;
        var tt = info.timerTime;
        if (ed != null && tt != null) {
            var d0 = (lapDistance == null) ? 0.0f : lapDistance;
            var t0 = (lapTime == null) ? 0 : lapTime;
            var dt = tt - t0;
            if (dt > 0) {
                var mps = (ed - d0) * 1000.0 / dt;
                if (mps < 0) { mps = 0.0f; }
                data2 = metric ? mps * 3.6 : mps * 2.23694;
            }
        }
        lapSpeed = data2;
/*        System.println(
            "speed : " + data1.format("%.1f") + ", " + 
            "lapCount :" + lapCount.format("%d") + ", " +
            "lastLapSpeed :" + lapSpeed.format("%.1f") + ", " +
            "lap : " + data2.format("%.1f")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speedLap_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => numberToSubString(data2),
            :unit2 => unit2
        };

    }

    function computeSpeedMax(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
        if (info has :maxSpeed) {
            val = info.maxSpeed;
            if (val != null) {
                data2 = metric ? val * 3.6 : val * 2.23694;
                unit2 = metric ? "K" : "M";
            }
        }
/*        System.println(
            "speed: " + data1.format("%.1f") + ", " + 
            "max : " + data2.format("%.1f")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speedMax_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => numberToSubString(data2),
            :unit2 => unit2
        };

    }

    // n초 이동평균. 아직 n초가 안 찼으면 있는 만큼 평균 (예전에는 처음 몇 초를 0 으로 표시)
    function getPowerNs(power, ns) {

        if (power == null) { power = 0; }
        if (arrPower == null) {
            arrPower = [power];
            return power;
        }
        var sizeArr = arrPower.size();
        if (sizeArr < ns) {
            arrPower.add(power);
            return meanArray(arrPower);
        }
        arrPower = pushArray(arrPower, power);
/*        System.println(
            "power: " + power.format("%d") + ", " +
            "Array Size: " + sizeArr.format("%d")
        );
*/
        return meanArray(arrPower);
    }

    function pushArray(array, obj) as Array {

    	array.add(obj);
    	array = array.slice(1, null);
    	return array;

    }

    function meanArray(array) as Float {

    	var sizeArr = array.size();
        if (sizeArr == 0) { return 0.0f; }
    	var sumArr = 0.0f;
    	var cntArr = 0;
    	for (var inc = 0; inc < sizeArr; inc++) {
			if (array[inc] != null) {
				sumArr += array[inc];
				cntArr++;
			}
			// null 은 건너뛴다 (예전에는 합계를 0 으로 되돌려 평균이 틀어졌음)
    	}
		if (cntArr == 0) { return 0.0f; }
		return sumArr/cntArr;

    }
    
    // NP : 30초 이동평균의 4제곱 평균의 4제곱근 (zzPowerPlus 와 같은 계산)
    //  - 페달을 멈춘 0W 구간도 포함해야 NP 가 부풀지 않는다 (예전에는 0W 를 건너뜀)
    //  - 아직 30초가 안 찼으면 지금까지의 NP(없으면 0)를 그대로 보여준다
    function getNpPower(power) {

        if (power == null) { power = 0; }
        if (npArrPower == null) {
            npArrPower = [power];
            return (lastNpPower == null) ? 0 : lastNpPower;
        }
        var sizeArr = npArrPower.size();
        if (sizeArr < 30) {
            npArrPower.add(power);
            return (lastNpPower == null) ? 0 : lastNpPower;
        }
        npArrPower = pushArray(npArrPower, power);
        var power30s = meanArray(npArrPower);
        return meanNpArray(power30s);

    }

    function meanNpArray(power30s) {

        // 첫 30초 평균이 그대로 NP. (예전에는 여기서 lastNpPower 를 저장하지 않아
        //  다음 호출에서 null 연산 오류가 났고, npCount 도 0 으로 초기화되지 않았다)
        if (npCount == null || npCount == 0 || lastNpPower == null) {
            npCount = 1;
            lastNpPower = power30s;
            return power30s;
        }
        // 누적 평균 : 샘플 수를 먼저 늘려야 첫 값이 버려지지 않는다
        npCount++;
        var oldF = (npCount - 1.0) / npCount;
        var newF = 1.0 / npCount;
        var calPower = Math.pow(lastNpPower,4.0) * oldF + Math.pow(power30s,4.0) * newF;
        calPower = Math.pow(calPower,0.25);
        lastNpPower = calPower;
        return calPower;

    }

    function computeSpeedPower3s(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentSpeed) {
            val = info.currentSpeed;
            if (val != null) {
                data1 = metric ? val * 3.6 : val * 2.23694;
                unit1 = metric ? "K" : "M";
            }
        }
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data2 = getPowerNs(val, 3);
                unit2 = "W";
            }
        }
/*        System.println(
            "speed: " + data1.format("%d") + ", " + 
            "power: " + data2.format("%d") + ", " 
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.speedPower3s_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => numberToSubString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computePower3s(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data1 = getPowerNs(val, 3);
                unit1 = "W";
            }
        }
/*        System.println(
            "power: " + data1.format("%d") + ", " + 
            "null : " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.power3s_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computePower3sAvg(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data1 = getPowerNs(val, 3);
                unit1 = "W";
            }
        }
        if (info has :averagePower) {
            val = info.averagePower;
            if (val != null) {
                data2 = val;
                unit2 = "W";
            }
        }
/*        System.println(
            "power: " + data1 + ", " + 
            "average : " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.power3sAvg_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computePower3sLap(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data1 = getPowerNs(val, 3);
                unit1 = "W";
            }
        }
        var oldF = 0.0f; var newF = 0.0f;
        if (lapPower == null) {
            lapPower = 0.0f;
        }
        unit2 = "W";
        if (lapCount > 0) {
            if (timerState) {
                oldF = (lapCount - 1.0) / lapCount;
                newF = 1.0 / lapCount;
                data2 = oldF * lapPower + newF * data1;
                lapPower = data2;
            } else {
                data2 = lapPower;         // 일시정지 중에는 랩 평균을 그대로 유지
            }
        } else {
            data2 = data1;          // 랩 시작 직후
            lapPower = data2;
        }
/*        System.println(
            "power: " + data1 + ", " + 
            "average : " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.power3sLap_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computePower3sNP(info, npPower) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data1 = getPowerNs(val, 3);
                unit1 = "W";
            }
        }
        data2 = npPower;
        unit2 = "W";
/*        System.println(
            "power: " + data1.format("%d") + ", " + 
            "npPower : " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.power3sNP_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computePower3sIF(info, npPower) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentPower) {
            val = info.currentPower;
            if (val != null) {
                data1 = getPowerNs(val, 3);
                unit1 = "W";
            }
        }
        if (FTP > 0) {
            data2 = npPower / FTP * 100.0;
            unit2 = "%";
        }
/*        System.println(
            "power: " + data1.format("%d") + ", " + 
            "IF : " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.power3sIF_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeCadence(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentCadence) {
            val = info.currentCadence;
            if (val != null) {
                data1 = val;
                unit1 = "R";
            }
        }
/*        System.println(
            "cadence: " + data1.format("%d") + ", " + 
            "null: " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.cadence_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computeCadenceAvg(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentCadence) {
            val = info.currentCadence;
            if (val != null) {
                data1 = val;
                unit1 = "R";
            }
        }
        if (info has :averageCadence) {
            val = info.averageCadence;
            if (val != null) {
                data2 = val;
                unit2 = "R";
            }
        }
/*        System.println(
            "cadence: " + data1.format("%d") + ", " + 
            "average: " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.cadenceAvg_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computeCadenceLap(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentCadence) {
            val = info.currentCadence;
            if (val != null) {
                data1 = val;
                unit1 = "R";
            }
        }
        unit2 = "R";
        if (lapCadCount > 0 && lapCadence != null) {
            data2 = Math.round(lapCadence);     // 0 rpm 을 뺀 평균 (compute 에서 누적)
        } else {
            data2 = data1;                      // 아직 표본이 없으면 현재 값
        }
/*        System.println(
            "cadence: " + data1.format("%d") + ", " + 
            "lap: " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.cadenceLap_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computeCadenceMax(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentCadence) {
            val = info.currentCadence;
            if (val != null) {
                data1 = val;
                unit1 = "R";
            }
        }
        if (info has :maxCadence) {
            val = info.maxCadence;
            if (val != null) {
                data2 = val;
                unit2 = "R";
            }
        }
/*        System.println(
            "cadence: " + data1.format("%d") + ", " + 
            "max: " + data2.format("%d")
        );
*/        
        return {
            :title => WatchUi.loadResource(Rez.Strings.cadenceMax_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computeCadenceHeartrate(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentCadence) {
            val = info.currentCadence;
            if (val != null) {
                data1 = val;
                unit1 = "R";
            }
        }
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                data2 = val;
                unit2 = "B";
            }
        }
/*        System.println(
            "cadence: " + data1.format("%d") + ", " + 
            "heartrate: " + data2.format("%d")
        );
*/        return {
            :title => WatchUi.loadResource(Rez.Strings.cadenceHeartrate_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function getHeartrate(info) {

        var val; var heartrate = 0;
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                heartrate = val;
            }
        }
        return [firstNumberToSuperString(heartrate),heartrate];

    }
    
    function computeHeartrate(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                data1 = val;
                unit1 = "B";
            }
        }
/*        System.println(
            "heart: " + data1.format("%d") + ", " + 
            "null: " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.heartrate_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeHeartrateAvg(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                data1 = val;
                unit1 = "B";
            }
        }
        if (info has :averageHeartRate) {
            val = info.averageHeartRate;
            if (val != null) {
                data2 = val;
                unit2 = "B";
            }
        }
/*        System.println(
            "heart: " + data1.format("%d") + ", " + 
            "average: " + data2.format("%d")
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.heartrateAvg_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeHeartrateLap(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                data1 = val;
                unit1 = "B";
            }
        }
        unit2 = "B";
        if (lapHrCount > 0 && lapHeartrate != null) {
            data2 = Math.round(lapHeartrate);   // 0 bpm 을 뺀 평균 (compute 에서 누적)
        } else {
            data2 = data1;                      // 아직 표본이 없으면 현재 값
        }
/*        System.println(
            "heart: " + data1 + ", " + 
            "lap: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.heartrateLap_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeHeartrateMax(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :currentHeartRate) {
            val = info.currentHeartRate;
            if (val != null) {
                data1 = val;
                unit1 = "B";
            }
        }
        if (info has :maxHeartRate) {
            val = info.maxHeartRate;
            if (val != null) {
                data2 = val;
                unit2 = "B";
            }
        }
/*        System.println(
            "heart: " + data1 + ", " + 
            "max: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.heartrateMax_title),
            :mode => _dualData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeElapsedTime(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :elapsedTime) {
            val = info.elapsedTime;
            if (val != null) {
                data1 = val / 1000;
                unit1 = "";
            }
        }
/*        System.println(
            "el. time: " + data1 + ", " + 
            "null " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.elapsedTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => getTimeString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }
    
    function computeTimerTime(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :timerTime) {
            val = info.timerTime;
            if (val != null) {
                data1 = val / 1000;
                unit1 = "";
            }
        }
/*        System.println(
            "timer time: " + data1 + ", " + 
            "null " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.timerTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => getTimeString(data1),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeRemainTime(info) {
        
        var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (mRemain != null) {
            data1 = mRemain;    // meter (코스 이탈 시에도 이어서 계산한 남은거리)
        }
        data2 = _avgMps;        // meter/sec (휴식 포함 평균)

        var remainTime = 0;
        if (mRemain != null && data2 > 0.5) {           // 0.5 m/s 미만이면 의미 없는 값이 나온다
            remainTime = data1 / data2;
        }
        var remainText = "--:--";
        if (remainTime > 0 && remainTime < 360000) {    // 100시간 미만일 때만 표시
            remainText = getTimeString(remainTime);
        }
/*        System.println(
            "remain distance: " + data1 + ", " + 
            "average speed: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.remainTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => remainText,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeEtaTime(info) {
        
        var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (mRemain != null) {
            data1 = mRemain;    // meter (코스 이탈 시에도 이어서 계산한 남은거리)
        }
        data2 = _avgMps;        // meter/sec (휴식 포함 평균)

        var remain = 0;
        if (mRemain != null && data2 > 0.5) {           // 0.5 m/s 미만이면 의미 없는 값이 나온다
            remain = data1 / data2;
        }
        var etaValid = (remain > 0 && remain < 360000);     // 100시간 미만일 때만 표시
        var etaTime = new Time.Moment(Time.now().value());
        if (etaValid) {
            var remainTime = new Time.Duration(remain.toNumber());
            etaTime = etaTime.add(remainTime);
        }
/*        System.println(
            "eta time: " + data1 + ", " + 
            "null " + data2
        );
*/
        var ETA = Time.Gregorian.info(etaTime, Time.FORMAT_SHORT);
        var etaText = "--:--";
        if (etaValid) {
            etaText = Lang.format("$1$:$2$", [ETA.hour.format("%02d"), ETA.min.format("%02d")]);
        }
        return {
            :title => WatchUi.loadResource(Rez.Strings.etaTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => etaText,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function getClockTime() {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        val = System.getClockTime();
/*        System.println(
            "timer time: " + data1 + ", " + 
            "null " + data2
        );
*/
        var clock = Lang.format("$1$:$2$", [val.hour, val.min.format("%02d")]);
        return {
            :title => WatchUi.loadResource(Rez.Strings.clockTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => clock,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeElapsedDistance(info) {

        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (info has :elapsedDistance) {
            val = info.elapsedDistance;
            if (val != null) {
                data1 = val;
                unit1 = "";
            }
        }
/*        System.println(
            "elapsed distance: " + data1 + ", " + 
            "null " + data2
        );
*/
        var getData = getDistanceString(data1);
        unit1 = getData[:unit];
        return {
            :title => WatchUi.loadResource(Rez.Strings.elapsedDistance_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => getData[:text],
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeGoalDistance(info) {
        
        var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        if (mRemain != null) {
            data1 = mRemain;    // 코스 이탈 시에도 이어서 계산한 남은거리
        }
/*        System.println(
            "goal distance: " + data1 + ", " + 
            "null " + data2
        );
*/
        var getData = getDistanceString(data1);
        unit1 = getData[:unit];
        var goalText = (mRemain == null) ? "--" : getData[:text];   // 코스가 없으면 0 대신 --
        return {
            :title => WatchUi.loadResource(Rez.Strings.goalDistance_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => goalText,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    function computeNextDistance(info) {
        
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        var haveNext = false;
        if (info has :distanceToNextPoint) {
            val = info.distanceToNextPoint;
            if (val != null) {
                data1 = val;
                haveNext = true;
            }
        }
/*        System.println(
            "next distance: " + data1 + ", " + 
            "null " + data2
        );
*/
        var getData = getDistanceString(data1);
        unit1 = getData[:unit];
        var nextText = haveNext ? getData[:text] : "--";    // 다음 지점이 없으면 0 대신 --
        return {
            :title => WatchUi.loadResource(Rez.Strings.nextDistance_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => nextText,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => data2.format("%d"),
            :unit2 => unit2
        };

    }

    // 여유시간 (BUF) : 컷오프 속도로 갔을 때 지금까지 벌어둔 시간 (zzJourneyPlus 와 같은 계산)
    //   여유 = 진행거리 / 컷오프속도 - 경과시간.  + 면 여유, - 면 뒤처진 것.
    //   컷오프 속도가 0 이면 "--:--"
    function computeBufferTime(info) {

        var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        var bufText = "--:--";
        if (limitMps > 0.0) {
            var buf = mProgress / limitMps - mElapsedSec;       // 초
            data1 = buf;
            if (buf < 0) {
                bufText = "-" + getTimeString(-buf);
            } else {
                bufText = "+" + getTimeString(buf);
            }
        }
        data2 = mProgress;
        return {
            :title => WatchUi.loadResource(Rez.Strings.bufferTime_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => bufText,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }

    function computeGears(info) {
        
        var gears = "_";
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :frontDerailleurIndex) {
            val = info.frontDerailleurIndex;
            if (val != null) {
                data1 = val;
                gears = val.format("%d");
            }
        }
        gears += "-";
        val = 0.0f;
        if (info has :rearDerailleurIndex) {
            val = info.rearDerailleurIndex;
            if (val != null) {
                data2 = val;
                gears += data2.format("%d");
            } else {
                gears += "_";
            }
        } else {
            gears += "_";
        }
/*        System.println(
            "fr gears: " + data1 + ", " + 
            "rr gears: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.gears_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => gears,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }
    
    function computeGearsCombo(info) {
        
        var gears = "__";
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :frontDerailleurSize) {
            val = info.frontDerailleurSize;
            if (val != null) {
                data1 = val;
                gears = val.format("%02d");
            }
        }
        gears += "·";
        val = 0.0f;
        if (info has :rearDerailleurSize) {
            val = info.rearDerailleurSize;
            if (val != null) {
                data2 = val;
                gears += data2.format("%02d");
            } else {
                gears += "__";
            }
        } else {
            gears += "__";
        }
        //gears = "46·33";  표시 테스트용
/*        System.println(
            "fr gears combo: " + data1 + ", " + 
            "rr gears combo: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.gearsCombo_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => gears,
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }
    
    function computeAltitude(info){
                
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :altitude) {
            val = info.altitude;
            if (val != null) {
                data1 = metric ? val : val * 3.28084;
                unit1 = metric ? "m" : "F";
            }
        }
/*        System.println(
            "altitude: " + data1 + ", " + 
            "null: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.altitude_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }

    function computeGrade(info) {

        var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
        data1 = grade[1];
        unit1 = "%";
/*        System.println(
            "grade: " + data1 + ", " + 
            "grade_text: " + grade[0] +
            "altitude: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.grade_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => grade[0],
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }

    function computeTotalAscent(info) {
                
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :totalAscent) {
            val = info.totalAscent;
            if (val != null) {
                data1 = metric ? val : val * 3.28084;
                unit1 = metric ? "m" : "F";
            }
        }
/*        System.println(
            "total ascent: " + data1 + ", " + 
            "null: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.totalAscent_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => data1.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }
 
    function computeRemainAscent(info) {
                
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :totalAscent) {
            val = info.totalAscent;
            if (val != null) {
                data1 = metric ? val : val * 3.28084;
                unit1 = metric ? "m" : "F";
            }
        }
        val = 0.0f;
        if (info has :elevationAtDestination) {
            val = info.elevationAtDestination;
            if (val != null) {
                data2 = metric ? val : val * 3.28084;
                unit2 = metric ? "m" : "F";
            }
        }
        var remainAscent = data2 - data1;
/*        System.println(
            "total ascent: " + data1 + ", " + 
            "goal ascent: " + data2
        );
*/
        if (remainAscent < 0) {
            remainAscent = 0;
        }
        return {
            :title => WatchUi.loadResource(Rez.Strings.remainAscent_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => remainAscent.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }
  
    function computeAscentDifference(info) {
                
        var val = 0.0f; var data1 = 0.0f; var unit1 = ""; var data2 = 0.0f; var unit2 = "";
		if (info has :totalAscent) {
            val = info.totalAscent;
            if (val != null) {
                data1 = metric ? val : val * 3.28084;
                unit1 = metric ? "m" : "F";
            }
        }
        val = 0.0f;
        if (info has :totalDescent) {
            val = info.totalDescent;
            if (val != null) {
                data2 = metric ? val : val * 3.28084;
                unit2 = metric ? "m" : "F";
            }
        }
        var diffAscent = data1 - data2;
/*        System.println(
            "total ascent: " + data1 + ", " + 
            "total descent: " + data2
        );
*/
        return {
            :title => WatchUi.loadResource(Rez.Strings.ascentDifference_title),
            :mode => _singleData,
            :data1 => data1,
            :text1 => diffAscent.format("%d"),
            :unit1 => unit1,
            :data2 => data2,
            :text2 => "",
            :unit2 => unit2
        };

    }

    // d : radian;
    function drawWindArrow(dc, colors, x, y, r, deg) {

        if (deg == null) { return; }
    	var rad = deg / 180.0 * Math.PI;
    	var rad2 = Math.PI * 0.8;
		var x1 = r * Math.sin(rad);
		var y1 = r * Math.cos(rad);
		var x2 = r * Math.sin(rad+rad2);
		var y2 = r * Math.cos(rad+rad2);
		var x3 = r * Math.sin(rad-rad2);
		var y3 = r * Math.cos(rad-rad2);

        if (deg < 0) { deg += 360; }
    	if (deg < 45) {
			dc.setColor(Graphics.COLOR_BLUE, -1);
		} else if (deg < 150) {
			dc.setColor(Graphics.COLOR_LT_GRAY, -1);
		} else if (deg < 210) {
			dc.setColor(Graphics.COLOR_RED, -1);
		} else if (deg < 315) {
			dc.setColor(Graphics.COLOR_LT_GRAY, -1);
		} else {
			dc.setColor(Graphics.COLOR_BLUE, -1);
		}  
        //dc.setColor(colors[:textColors], -1);
		dc.fillPolygon([[x + x1, y - y1], [x + x2, y - y2], [x + x3, y - y3]]);

    }

    // wind heading, North : 0, East = 90, South = 180, West = 270
    // 바람 : zzWeatherPlus 와 같은 방식
    //  - 진행방향은 track -> currentHeading 순, 둘 다 없으면 마지막 값 유지 (정지 중 화살표가 북쪽으로 튀던 문제)
    //  - 풍향은 현재 관측 -> 시간별 예보(2시간 이내) -> 마지막 값(1시간 이내) 순 (폰 연결이 잠깐 끊겨도 유지)
    //  - 바람 정보가 아예 없으면 null 을 돌려줘 화살표를 그리지 않는다
    function computeWindDegree(info) {

        if ((info has :track) && info.track != null) {
            _heading = Math.toDegrees(info.track).toFloat();
        } else if ((info has :currentHeading) && info.currentHeading != null) {
            _heading = Math.toDegrees(info.currentHeading).toFloat();
        }

        var from = WeatherData.windBearing();
        if (from == null) {
            return ["", null];
        }

        // 0 = 뒷바람(화살표 위), 180 = 맞바람(아래). 예전에는 풍향 대신 진행방향을 빼서 늘 -180 고정이었다
        var rr = from - _heading - 180.0;
        while (rr >= 180.0) { rr -= 360.0; }
        while (rr < -180.0) { rr += 360.0; }
        return [rr.format("%d"), rr];

    }

    // 경사도 : zzGradePlus 와 같은 계산
    //  1) 한 구간에 속도를 정확히 _div 개 누적 (기존에는 첫 구간만 _div-1 개라 경사가 부풀려짐)
    //  2) 재출발 후에는 첫 계산값으로 필터를 채워 바로 실제 경사도 표시 (기존에는 0부터 서서히 상승)
    //  3) 정지/저속 구간에서는 0 이 아니라 마지막 경사도를 유지
    function getGrade(info) {
        var oldGrade = grade;
        if (!(info has :currentSpeed)) {
            return oldGrade;
        }
        var spd = info.currentSpeed;
        if (spd == null) { spd = 0.0f; }

        _way += spd;
        _div_i++;
        if (_div_i < _div) {
            return oldGrade;                        // 구간이 찰 때까지 이전 값 유지
        }
        var way = _way;
        _way = 0.0f;
        _div_i = 0;

        var altitude = info.altitude;
        if (altitude == null) {
            _init = true;
            _seed = true;
            return ["-.-", 0.0f];
        }
        if (way < 3 || spd < 0.5) {                 // 정지/저속 : 다음 이동 때 기준 고도부터 다시
            _init = true;
            _seed = true;
            return oldGrade;
        }
        if (_init) {                                // 이번 구간은 기준 고도만 잡는다
            _newAlt = altitude;
            _init = false;
            return oldGrade;
        }
        _oldAlt = _newAlt;
        _newAlt = altitude;

        var g = ((_newAlt - _oldAlt) / way);
        if (_seed) {                                // 재출발 직후 : 첫 값으로 필터를 채움
            _filter.reset(g);
            _seed = false;
        }
        var gf = _filter.push_back(g);              // gain = 100/N 이라 결과는 %

        if (gf.abs() < 50) {
            var rValue = Math.round(gf * 10.0f);
            rValue /= 10.0f;
            if (rValue.abs() < 10) {
                return [rValue.format("%.1f"), rValue];
            }
            return [rValue.format("%d"), rValue];
        }
        return oldGrade;                            // +-50% 이상은 버리고 이전 값 유지
    }

    function filterInit() {
        var _filterlen = getFilterLen();
        if (_filterlen == null) { _filterlen = 3; }
        _filter = new DataFieldUtils.AvgFilter(_filterlen, 0.0f, 100.0f / _filterlen);
        _init = true;
        _seed = true;
    }

    function getFilterLen() {
        // var l = Application.Properties.getValue("filterlen");
        return 3;                   // zzGradePlus 기본값 : 3구간(약 9초) 이동평균
    }

    function onTimerLap() {
        lapCount = 0;
        lapCadCount = 0;
        lapHrCount = 0;
        lapSpeed = null;
        lapPower = null;
        lapCadence = null;
        lapHeartrate = null;

        // Lap 속도 기준점 : 랩이 바뀐 순간의 주행거리와 타이머 시간 (zzSpeedPlus 와 같은 방식)
        lapDistance = null;
        lapTime = null;
        var info = Activity.getActivityInfo();
        if (info != null) {
            if (info.elapsedDistance != null) { lapDistance = info.elapsedDistance; }
            if (info.timerTime != null) { lapTime = info.timerTime; }
        }
    }

	function onTimerReset() {
        init_variables();
    }

    function onUpdate(dc as Dc) as Void {

        var width = dc.getWidth();

        // 배경색 (설정 bgMode)
        //   0 자동  : 1050·1060 은 기기 화면과 같은 색으로 칠한다 (#17181D / #DCDCDC)
        //   1 그대로 : 기기가 알려준 검정·흰색 그대로
        var sysBg = getBackgroundColor();
        var sysClear = (sysBg == Graphics.COLOR_TRANSPARENT);   // 기기가 "투명"이라고 알려준 경우
        // 투명이면 배경색으로 주야를 알 수 없으니 기기 야간 모드를 본다
        if (sysClear) { readNightMode(); }
        var bgIsBlack = (sysBg == Graphics.COLOR_BLACK) || (sysClear && mNightMode);
        var soft = (mBgMode == BG_AUTO) && (gEdgeModel == _edge1050);   // 1050 / 1060
        // 밝은 배경은 1050/1060 도 순흰색이다 (전에 0xDCDCDC 로 칠했더니 회색으로 보인다는 제보)
        var backgroundColor = bgIsBlack ? (soft ? 0x17181D : Graphics.COLOR_BLACK)
                                        : Graphics.COLOR_WHITE;
        var textColor = bgIsBlack ? Graphics.COLOR_WHITE : Graphics.COLOR_BLACK;
        // 늘 칠한다. 칠하지 않으면 앞 화면 글자가 안 지워져 겹쳐 보인다
        var clearColor = backgroundColor;
        var colors = {
            :backgroundColor => backgroundColor,
            :bgIsBlack => bgIsBlack,
            :textColor => textColor,
            :barColor => Graphics.COLOR_LT_GRAY
        };

        var themedItems = {
            :uppertitle => View.findDrawableById("titleU") as Text,
            :upperData => View.findDrawableById("valueU") as Text,
            :upperData1 => View.findDrawableById("value1U") as Text,
            :upperData2 => View.findDrawableById("value2U") as Text,
            :lowertitle => View.findDrawableById("titleL") as Text,
            :lowerData => View.findDrawableById("valueL") as Text,
            :lowerData1 => View.findDrawableById("value1L") as Text,
            :lowerData2 => View.findDrawableById("value2L") as Text
        };

        (View.findDrawableById("Background") as Text).setColor(clearColor);
        
        themedItems[:uppertitle].setColor(colors[:textColor]);
        themedItems[:upperData].setColor(colors[:textColor]);
        themedItems[:upperData1].setColor(colors[:textColor]);
        themedItems[:upperData2].setColor(colors[:textColor]);
        themedItems[:lowertitle].setColor(colors[:textColor]);
        themedItems[:lowerData].setColor(colors[:textColor]);
        themedItems[:lowerData1].setColor(colors[:textColor]);
        themedItems[:lowerData2].setColor(colors[:textColor]);

        // 주행 중에는 항목 이름을 숨기고 값을 크게 쓴다 (원래 zzDashboard 동작).
        // 멈추면 칸 크기와 상관없이 모든 화면에서 이름이 다시 나온다.
        mTitleOn = !timerState;
        mBigWanted = mCanBig && !mTitleOn;

        themedItems[:upperData].setVisible(false);
        themedItems[:upperData1].setVisible(false);
        themedItems[:upperData2].setVisible(false);
        themedItems[:lowerData].setVisible(false);
        themedItems[:lowerData1].setVisible(false);
        themedItems[:lowerData2].setVisible(false);

        if (dUpperData != null) {
            themedItems[:uppertitle].setText(dUpperData[:title]);
            if (dUpperData[:mode] == _singleData) {
                themedItems[:upperData].setFont(pickFont(dc, dUpperData, (width * 92) / 100));
                themedItems[:upperData].setVisible(true);
                themedItems[:upperData].setText(dUpperData[:text1]);
            } else {
                var uFont = pickFont(dc, dUpperData, (width * 45) / 100);
                themedItems[:upperData1].setFont(uFont);
                themedItems[:upperData2].setFont(uFont);
                themedItems[:upperData1].setVisible(true);
                themedItems[:upperData2].setVisible(true);
                themedItems[:upperData1].setText(dUpperData[:text1]);
                themedItems[:upperData2].setText(dUpperData[:text2]);
            }
        }

        if (dLowerData != null) {
            themedItems[:lowertitle].setText(dLowerData[:title]);
            if (dLowerData[:mode] == _singleData) {
                // 추가 데이터가 오른쪽에 함께 나오면 값이 쓸 수 있는 폭이 좁다
                var lFont = pickFont(dc, dLowerData, (width * (mShowExtraData ? 60 : 92)) / 100);
                themedItems[:lowerData].setFont(lFont);
                themedItems[:lowerData].setVisible(true);
                themedItems[:lowerData].setText(dLowerData[:text1]);
                if (mShowExtraData) {
                    var font = lFont;
                    var textWidth = dc.getTextWidthInPixels(dLowerData[:text1], font);
                    themedItems[:lowerData].locX = width * 0.03 + textWidth * 0.5;
                    var font2 = Graphics.FONT_XTINY;
                    var textWidth2 = dc.getTextWidthInPixels(dLowerData[:title], font2);
                    if (textWidth2 > textWidth) {
                        themedItems[:lowertitle].locX = width * 0.03 + textWidth2 * 0.5;
                    } else {
                        themedItems[:lowertitle].locX = width * 0.03 + textWidth * 0.5;
                    }
                }
            } else {
                var lFont2 = pickFont(dc, dLowerData, (width * 45) / 100);
                themedItems[:lowerData1].setFont(lFont2);
                themedItems[:lowerData2].setFont(lFont2);
                themedItems[:lowerData1].setVisible(true);
                themedItems[:lowerData2].setVisible(true);
                themedItems[:lowerData1].setText(dLowerData[:text1]);
                themedItems[:lowerData2].setText(dLowerData[:text2]);
                themedItems[:lowertitle].locX = width * 0.5;
            }
        }

        themedItems[:uppertitle].setVisible(mTitleOn);
        themedItems[:lowertitle].setVisible(mTitleOn);

        View.onUpdate(dc);

        if (mShowHeartZoneBar) {
            drawHeartZoneBar(dc, colors);
        }
        if (mShowPowerZoneBar) {
            drawPowerZoneBar(dc, colors);    
        }
        if (mShowExtraData) {
            if (dLowerData != null && dLowerData[:mode] == _singleData) {
                drawExtraData(dc, colors);
            }
        }

    }

    // 값에 쓸 폰트를 고른다. 큰 폰트로 썼을 때 limit 보다 넓어지면 작은 폰트로 돌아간다
    private function pickFont(dc, d, limit) {
        if (!mBigWanted) { return mFontSmall; }
        if (dc.getTextWidthInPixels(d[:text1], mFontBig) > limit) { return mFontSmall; }
        if (d[:mode] != _singleData
            && dc.getTextWidthInPixels(d[:text2], mFontBig) > limit) { return mFontSmall; }
        return mFontBig;
    }

    function drawExtraData(dc, colors) {

        var width = dc.getWidth();
        var height = dc.getHeight();

        dc.setColor(colors[:textColor], -1);
        switch (mExtraData) {
            case _HRZ:
                if (mTitleOn) {
                    dc.drawText(width * 0.97, height * 0.52, Graphics.FONT_XTINY, "HRZ" , Graphics.TEXT_JUSTIFY_RIGHT);
                }
                dc.drawText(width * 0.97, height * 0.78, mFontSmall, currentZone , Graphics.TEXT_JUSTIFY_RIGHT|Graphics.TEXT_JUSTIFY_VCENTER);
                break;
            case _PWZ:
                if (mTitleOn) {
                    dc.drawText(width * 0.97, height * 0.52, Graphics.FONT_XTINY, "PWZ" , Graphics.TEXT_JUSTIFY_RIGHT);
                }
                dc.drawText(width * 0.97, height * 0.78, mFontSmall, currentZone , Graphics.TEXT_JUSTIFY_RIGHT|Graphics.TEXT_JUSTIFY_VCENTER);
                break;
            case _Wind:
                drawWindArrow(dc, colors, width * 0.9, height * 0.75, 
                    width * 0.07, dExtraData[1]);
                break;
            case _Grade:
                if (mTitleOn) {
                    dc.drawText(width * 0.97, height * 0.52, Graphics.FONT_XTINY, "Grade" , Graphics.TEXT_JUSTIFY_RIGHT);
                }
                var gRound = 0.5;                       // 내리막은 내림이 아니라 반올림
                if (grade[1] < 0) { gRound = -0.5; }
                dc.drawText(width * 0.97, height * 0.78, mFontSmall, (grade[1] + gRound).format("%d") , Graphics.TEXT_JUSTIFY_RIGHT|Graphics.TEXT_JUSTIFY_VCENTER);
                break;
            case _Heartrate:
                if (mTitleOn) {
                    dc.drawText(width * 0.97, height * 0.52, Graphics.FONT_XTINY, "HR" , Graphics.TEXT_JUSTIFY_RIGHT);
                }
                dc.drawText(width * 0.97, height * 0.78, mFontSmall, dExtraData[0] , Graphics.TEXT_JUSTIFY_RIGHT|Graphics.TEXT_JUSTIFY_VCENTER);
                break;
            default:
        }

    }

    function drawHeartZoneBar(dc, colors) {

        var hrzColor = [
        	Graphics.COLOR_DK_GRAY,
	        Graphics.COLOR_LT_GRAY,
    	    Graphics.COLOR_BLUE,
        	Graphics.COLOR_DK_GREEN,
        	Graphics.COLOR_YELLOW,
    	    Graphics.COLOR_RED
		];
		if (!colors[:bgIsBlack]) {
			hrzColor = [
				Graphics.COLOR_LT_GRAY,
	    	    Graphics.COLOR_LT_GRAY,
    	    	Graphics.COLOR_BLUE,
        		Graphics.COLOR_GREEN,
        		Graphics.COLOR_YELLOW,
    		    Graphics.COLOR_RED
            ];
        }
        
        var width = dc.getWidth();
        var height = dc.getHeight();
        var edge = 4;
        var zone_w = (width - edge * 2) / 5;
        var y = height * 0.5;
        var y_bar = y - edge * 0.5;
        for (var i = 0; i < 5; i++) {
            dc.setColor(hrzColor[i+1],-1);
            dc.fillRectangle(edge + zone_w * i, y_bar, zone_w - 1, edge);
        }
        
		var center;
        var vcenter = y_bar;
        if (currentZone == 0) {
        	center = edge;
        } else if (currentZone == 5 && Z_decimal == 1) {
        	center = edge + zone_w * 5;
        } else {
        	center = edge + zone_w * (currentZone-1) + zone_w * Z_decimal;
        }
        dc.setColor(colors[:textColor], -1);
        dc.fillPolygon([[center - edge, vcenter + edge], [center, vcenter], [center + edge, vcenter + edge]]);

    }

    function drawPowerZoneBar(dc, colors) {
        
        var pwzColor = [
			Graphics.COLOR_DK_GRAY,
	        Graphics.COLOR_DK_BLUE,
    	    Graphics.COLOR_DK_GREEN,
        	Graphics.COLOR_ORANGE,
        	Graphics.COLOR_PURPLE,
    	    Graphics.COLOR_DK_RED,
    	    Graphics.COLOR_DK_RED,
    	    Graphics.COLOR_BLACK
		];
        if (!colors[:bgIsBlack]) {
            pwzColor = [
				Graphics.COLOR_LT_GRAY,
		        Graphics.COLOR_BLUE,
    		    Graphics.COLOR_GREEN,
        		Graphics.COLOR_YELLOW,
        		Graphics.COLOR_PINK,
    	    	Graphics.COLOR_RED,
    	    	Graphics.COLOR_RED,
    	    	Graphics.COLOR_WHITE
			];
        }

        var width = dc.getWidth();
        var height = dc.getHeight();
        var edge = 4;
        var zone_w = (width - edge * 2) / 7.0;
        var y = height * 0.5 - edge * 0.5;

        for (var i = 0; i < 7; i++) {
            dc.setColor(pwzColor[i], -1);
            dc.fillRectangle(edge + zone_w * i, y, zone_w -1, edge);
        }

        var center;
        var vcenter = height * 0.5 - edge * 0.5;
        if (currentZone == 7 && Z_decimal == 1) {
            center = edge + zone_w * 7;
        } else {
            center = edge + zone_w * (currentZone-1) + zone_w * Z_decimal;
        }
        dc.setColor(colors[:textColor], -1);
        dc.fillPolygon([[center - edge, vcenter + edge], [center, vcenter], [center + edge, vcenter + edge]]);
    }

    // zzSpeedPlus 와 같은 방식 : 10배 한 값을 먼저 반올림한 뒤 정수/소수로 나눈다.
    // (정수부와 소수부를 따로 반올림하면 29.96 이 "29.0" 으로, -0.5 가 "0.5" 로 나왔음)
    function numberToSubString(number) {

        if (gEdgeModel == _edge840) {
            return number.format("%.1f");
        }

        var neg = (number < 0);
        if (neg) { number *= -1.0; }

        var v10 = (number * 10.0 + 0.5).toNumber();
        var int = v10 / 10;
        var dec = v10 % 10;
        var decimal = ["₀","₁","₂","₃","₄","₅","₆","₇","₈","₉"][dec];

        if (neg) {
            return "-" + int.format("%d") + "." + decimal;
        }
        return int.format("%d") + "." + decimal;

    }

    function firstNumberToSuperString(number) {
        
        var int;
        var hundred;

        if (number > 999) { number = 999; }          // 배열 범위 밖 방지
        if (number > 99) {
            hundred = (number / 100).toNumber();
            int = number % 100;
        } else {
            hundred = 0;
            int = number;
        }
        // ⁰⁴⁵⁶⁷⁸⁹¹²³
        var super = ["⁰","¹","²","³","⁴","⁵","⁶","⁷","⁸","⁹"][hundred];
        return super + int.format("%02d");

    }

    function getTimeString(time) {

        time = time.toNumber();
        var hour = 0; var min = 0; var sec = 0;
        var timeText = "";
        if (time < 3600) {
            min = time / 60;
            sec = time % 60;
            timeText = Lang.format("$1$:$2$", [min.format("%02d"), sec.format("%02d")]);
        } else {
            time /= 60;
            hour = time / 60;
            min = time % 60;
            timeText = Lang.format("$1$:$2$", [hour.format("%02d"), min.format("%02d")]);
        }
/*        System.println(
            "time: " + time + ", " +
            "hour: " + hour + ", " +
            "min: " + min + ", " +
            "sec: " + sec
        );
*/
        return timeText;

    }

    function getDistanceString(meter) {

        var distance;
        if (metric) {
            if (meter < 1000) {
                return {
                    :text => meter.format("%d"),
                    :unit => "m"
                };
            } 
            if (meter < 10000) {
                distance = meter / 1000.0;
                return {
                    :text => distance.format("%.2f"),
                    :unit => "K"
                };
            } 
            if (meter < 100000) {
                distance = meter / 1000.0;
                return {
                    :text => distance.format("%.1f"),
                    :unit => "K"
                };
            }
            distance = meter / 1000.0;
            return {
                :text => distance.format("%d"),
                :unit => "K"
            };
        }
        var feet = meter * 3.28084;
        if (feet < 1000) {
            return {
                :text => feet.format("%d"),
                :unit => "F"
            };
        }
        if (feet < 10000) {
            distance = feet / 1000.0;
            return {
                :text => distance.format("%.2f"),
                :unit => "M"
            };
        }
        if (feet < 100000) {
            distance = feet / 1000.0;
            return {
                :text => distance.format("%.1f"),
                :unit => "M"
            };
        }
        distance = feet / 1000.0;
        return {
            :text => distance.format("%d"),
            :unit => "M"
        };
    }

}