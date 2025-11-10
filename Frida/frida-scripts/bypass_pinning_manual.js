console.log("[*] Script loaded.");

Java.perform(function() {
    console.log("[ * ] Starting implementation override.")
    var MainActivity = Java.use("tech.httptoolkit.pinning_demo.MainActivity");
    MainActivity.doesCertMatchPin.implementation = function(pin){
        console.log("[ + ] PIN check successfully bypassed!")
        return true;
    }
});