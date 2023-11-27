
function setRoute(path){
  if (path != window.location.pathname) {
    window.history.pushState({}, "", path);
  }
}

function titleize(str, lowerCaseBefore = true) {
  if (typeof str !== 'string') {
    console.log("Called Titleize for non string");
    return str;
    }
    if (lowerCaseBefore == true)
      str = str.toLowerCase();
    return str.replace(/(?:^|[\s_])[a-z]/g, x => x.replace(/_/, " ").toUpperCase());
}

function  isDate(txtDate)
{
    
    var currVal = txtDate;
    
    if(currVal == '' || currVal.length<=0)
    {
        
        return 'Date cannot be blank!';
    }
    
    return '';
}

function yyyymmdd() {
    var now = new Date();
    var y = now.getFullYear();
    var m = now.getMonth() + 1;
    var d = now.getDate();
    var mm = m < 10 ? '0' + m : m;
    var dd = d < 10 ? '0' + d : d;
    return '' + y +'-'+ mm+'-' + dd;
}

function getToday() {
    var date = new Date();
    return convertDateString(date);
}

function convertDateString(date)
{
    var today = date.toLocaleDateString('en-GB', {
       day: 'numeric', month: 'short', year: 'numeric', hour: 'numeric', minute: 'numeric', second: 'numeric', hour12: true
    }).replace('am', 'AM').replace('pm', 'PM').replace(',', ' '); //I am commenting the -because I am getting some funny '-' where not necessary
    /*var today = date.toLocaleDateString('en-GB', {
       day: 'numeric', month: 'short', year: 'numeric'}).replace(/ /g, '-');*/
    return today;
}
function showOnlyDateString(date)
{
    var today = date.toLocaleDateString('en-GB', {
       day: 'numeric', month: 'short', year: 'numeric'}).replace(/ /g, '-');
    return today;
}
function showDateTimeString(date)
{
    var today = date.toLocaleDateString('en-GB', {
       day: 'numeric', month: 'short', year: 'numeric', hour: 'numeric', minute: 'numeric', hour12: true
    }).replace('am', 'AM').replace('pm', 'PM').replace(',', ' ');
    return today;
}
function isNumeric(n) {
    return !isNaN(parseFloat(n)) && isFinite(n);
}
function isPositiveInteger(str)
{
    return /^\+?(0|[0]*[1-9]\d*)$/.test(str);
} 
function isPositiveFloat(str)
{
    return /^[0-9]+(?:\.[0-9]+)?$/.test(str);
}

function humanize(str) {
  return str
      .replace(/^[\s_]+|[\s_]+$/g, '')
      .replace(/[_\s]+/g, ' ')
      .replace(/^[a-z]/, function(m) { return m.toUpperCase(); });
}

function convert_exception_array_to_string(array)
{
  return array.join();
}
function debounce(func, wait) {
  let timeout;
  return function(...args) {
    const context = this;
    if (timeout) clearTimeout(timeout);
    timeout = setTimeout(() => {
      timeout = null;
      func.apply(context, args);
    }, wait);
  };
}

