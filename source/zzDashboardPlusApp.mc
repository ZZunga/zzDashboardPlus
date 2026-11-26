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
    function getInitialView() as [Views] or [Views, InputDelegates] {
        dataField = new zzDashboardPlusView();
        return [ dataField ];
    }

    function onSettingsChanged() {
        dataField.init_variables();
    }

}

function getApp() as zzDashboardPlusApp {
    return Application.getApp() as zzDashboardPlusApp;
}