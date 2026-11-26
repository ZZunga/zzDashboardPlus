using Toybox.Lang;
using Toybox.Time;
using Toybox.Weather;

// Weather API 래퍼 (zzWeatherPlus 에서 가져옴). 모든 필드를 null 체크한다.
//  - 예전 코드는 cc.windBearing.toFloat() 를 먼저 부르고 null 검사를 뒤에 해서,
//    풍향이 없는 지역/시간대에는 그 자리에서 오류가 났다.
//  - 폰 연결이 잠깐 끊기거나 설정 저장으로 앱이 다시 시작되면 현재 관측값이 비는 경우가 있어서,
//    바로 사라지지 않게 예보와 마지막 값으로 이어 받는다.
module WeatherData {

    var _lastWind = null;
    var _lastWindAt = 0;

    // 바람이 불어오는 방향(도, 북=0 시계방향) 또는 null
    //  1) 현재 관측값 (CurrentConditions)
    //  2) 없으면 시간별 예보 중 지금 시각에 가장 가까운 것 (2시간 이내)
    //  3) 그래도 없으면 마지막으로 받은 값 (1시간 이내)
    function windBearing() {
        if (!(Toybox has :Weather)) {
            return null;
        }
        var now = Time.now().value();
        var b = _bearingNow();
        if (b == null) {
            b = _bearingFromForecast(now);
        }
        if (b != null) {
            _lastWind = b;
            _lastWindAt = now;
            return b;
        }
        if (_lastWind != null && now - _lastWindAt < 3600) {
            return _lastWind;
        }
        return null;
    }

    function _bearingNow() {
        try {
            var cc = Weather.getCurrentConditions();
            if (cc == null || cc.windBearing == null) {
                return null;
            }
            return cc.windBearing.toFloat();
        } catch (ex) {
            return null;
        }
    }

    function _bearingFromForecast(now) {
        try {
            var hf = Weather.getHourlyForecast();
            if (hf == null) {
                return null;
            }
            var best = null;
            var bestD = 7200;                       // 2시간 넘게 떨어진 예보는 쓰지 않음
            for (var i = 0; i < hf.size(); i++) {
                var f = hf[i];
                if (f == null || f.forecastTime == null || f.windBearing == null) {
                    continue;
                }
                var d = f.forecastTime.value() - now;
                if (d < 0) { d = -d; }
                if (d < bestD) {
                    bestD = d;
                    best = f.windBearing.toFloat();
                }
            }
            return best;
        } catch (ex) {
            return null;
        }
    }

}
