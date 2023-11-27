Date.prototype.toFormattedString = function(include_time) {
	var hour;
    // var str = this.getFullYear() + "-" + Date.padded2(this.getMonth() + 1) + "-" +Date.padded2(this.getDate());
  var monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];  
  var str = Date.padded2(this.getDate()) + "-" + (monthNames[this.getMonth()]) + "-" + this.getFullYear();
    if (include_time) {
        hour = this.getHours();
        str += " " + this.toLocaleTimeString().replace(/([\d]+:[\d]{2})(:[\d]{2})(.*)/, "$1$3")
    }
    return str;
};

Date.parseFormattedString = function (string) {

    var regexp = "([0-9]{2})(-([a-zA-Z]{3})(-([0-9]{4})" + 
        "( ([0-9]{1,2}):([0-9]{2})" +
        "?)?)?)?"; 

    var d = string.match(new RegExp(regexp, "i"));
    if (d === null) {
        return Date.parse(string); // at least give javascript a crack at it.
    }
    date = new Date(string.replace(/-/g, ' '));
    return date; 
};