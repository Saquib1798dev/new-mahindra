
var TRACKING_PERIOD = 15 * 60 * 1000 // 15 minutes;

function alertMyPosition(position) {
    $('#geo').html(new Date(position.timestamp) + ": " + position.coords.latitude + ", " + position.coords.longitude );
    var savedlat = $('input[name="phone_geolocation[lat]"]').attr("value");
    var savedlng = $('input[name="phone_geolocation[lng]"]').attr("value");
    if (position.coords.latitude != savedlat || position.coords.longitude != savedlng){
        $.ajax({
            type: "GET",
            url: "/mobile/phone_geolocations/track", 
            processData: false, 
            data:  "phone_geolocation[logged_at]=" + new Date(position.timestamp)  + ";phone_geolocation[lat]=" +  position.coords.latitude +";phone_geolocation[lng]=" +position.coords.longitude +";" + "phone_geolocation[phone_number]=" +$('input[name="phone_geolocation[phone_number]"]').attr("value"), 
            success: function() {
                $('input[name="phone_geolocation[lat]"]').attr("value",position.coords.latitude)
                $('input[name="phone_geolocation[lng]"]').attr("value",position.coords.longitude)
                setTimeout(getLocation, TRACKING_PERIOD);
            }
        });
    }else {
        setTimeout(getLocation, TRACKING_PERIOD);
    }
  
}

function noLocation(error) {
    $('#geo').html("No location info available. Error code: " + error.code );
    setTimeout(getLocation, TRACKING_PERIOD);
}
 
function getLocation(){
    if ($('#geo').length > 0){
        $.geolocation.get({
            success: alertMyPosition, 
            fail: noLocation, 
            option: {
                enableHighAccuracy: true
            }
        } );
    }
}


function startTracking(){ 
    getLocation();
}
