import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class zzDashboardPlusApp extends Application.AppBase {

    private var dataField;

    function initialize() {
        AppBase.initialize();
    }

    // onStart() is called on application start up
    function onStart(state as Dictionary?) as Void {
    }

    // onStop() is called when your application is exiting
    function onStop(state as Dictionary?) as Void {
    }

    //! Return the initial view of your application here
    // 업데이트한 기기의 설정 화면에도 새 버전이 보이게 덮어쓴다.
    // onStart() 는 백그라운드에서도 불려 설정을 못 쓰므로 여기서 한다
    const APP_VERSION = "1.0.3";

    function getInitialView() as [Views] or [Views, InputDelegates] {
        if (Application.Properties.getValue("appVersion") != APP_VERSION) {
            migrate();
            Application.Properties.setValue("appVersion", APP_VERSION);
        }
        dataField = new zzDashboardPlusView();
        return [ dataField ];
    }

    // 1.0.2 까지는 스위치 두 쌍(계산 / 직접 입력)으로 정했다. 이제 "계산기준"
    // 목록 하나로 정하므로 보던 존이 바뀌지 않게 옮겨 준다
    //   직접 입력 켬 -> 7(수동) / 계산 끔 -> 8(기기 프로필) / 그 외 -> 쓰던 계산 방식 그대로
    hidden function migrate() as Void {
        try {
            if (Application.Properties.getValue("manualHeartZone") == true) {
                Application.Properties.setValue("calcTypeHZ", 7);
            } else if (Application.Properties.getValue("calcHeartZone") == false) {
                Application.Properties.setValue("calcTypeHZ", 8);
            }
            if (Application.Properties.getValue("manualPowerZone") == true) {
                Application.Properties.setValue("calcTypePZ", 7);
            } else if (Application.Properties.getValue("calcPowerZone") == false) {
                Application.Properties.setValue("calcTypePZ", 8);
            }
        } catch (ex) {
        }
    }

    function onSettingsChanged() {
        dataField.init_variables();
    }

}

function getApp() as zzDashboardPlusApp {
    return Application.getApp() as zzDashboardPlusApp;
}