class ScormBridge {
  static const String javascriptCode = '''
    (function() {
      // Local tracking state object
      var trackingData = {};

      window.API = {
        LMSInitialize: function(param) {
          trackingData["cmi.core.lesson_status"] = "incomplete";
          window.flutter_inappwebview.callHandler('ScormTracking', 'LMSInitialize', trackingData);
          return "true";
        },
        LMSGetValue: function(element) {
          return trackingData[element] || "";
        },
        LMSSetValue: function(element, value) {
          trackingData[element] = value;
          window.flutter_inappwebview.callHandler('ScormTracking', 'LMSSetValue', { "variable": element, "value": value });
          return "true";
        },
        LMSCommit: function(param) {
          window.flutter_inappwebview.callHandler('ScormTracking', 'LMSCommit', trackingData);
          return "true";
        },
        LMSFinish: function(param) {
          if(!trackingData["cmi.core.lesson_status"] || trackingData["cmi.core.lesson_status"] === "incomplete") {
            trackingData["cmi.core.lesson_status"] = "completed";
          }
          window.flutter_inappwebview.callHandler('ScormTracking', 'LMSFinish', trackingData);
          return "true";
        },
        LMSGetLastError: function() { return 0; },
        LMSGetErrorString: function(errorCode) { return "No Error"; },
        LMSGetDiagnostic: function(errorCode) { return "No Diagnostic info"; }
      };
      
      // Support SCORM 2004 standard calls matching SCORM 1.2 routing logic
      window.API_1484_11 = {
        Initialize: window.API.LMSInitialize,
        GetValue: window.API.LMSGetValue,
        SetValue: window.API.LMSSetValue,
        Commit: window.API.LMSCommit,
        Terminate: window.API.LMSFinish,
        GetLastError: window.API.LMSGetLastError,
        GetErrorString: window.API.LMSGetErrorString,
        GetDiagnostic: window.API.LMSGetDiagnostic
      };
      
      console.log("Offline SCORM LMS Engine Native Hook Active.");
    })();
  ''';
}