// Javascript functions common to both mobile and core application

// Some ajax helper methods
callAjax = function(url, data, successFn, errorFn, options) {
  if (isVoid(options)) {
    options = {};
  }

  if (isVoid(data.authenticity_token)) {
    data.authenticity_token = getAuthToken();
  }

  $.ajax({
    data: data,
    dataType: options['dataType'] || 'script', 
    success: successFn || defaultSuccessFn,
    error: errorFn || defaultErrorFn,
    type: options['operation'] || 'get',
    url: url
  });
};

defaultErrorFn = function() {
  console.log('Error in calling Ajax');
};

defaultSuccessFn = function() {
  console.log('Successfully Called Ajax');
};

parseAjaxJsonReply = function(data, dflt) {
  var result = dflt || {};

  if (!isVoid(data)) {
    try {
      result = $.parseJSON(data)[0];
    } catch (e) {
      // not json. let us return blank/default
    }
  }
  return result;
};

ajaxInput = function(data) {
  var retString = "";

  $.each(data, function(key, val) {
    retString = prefixAnd(retString) + key + '=' + val;
  });

  return retString;
}

// generic utilities
isVoid = function(data) {
  return (data === null || data === undefined || $.trim(data) === '')
};

prefixAnd = function(str) {
  return (str.length ===  0) ? str : str += '&';
};

var highlight_selected_menu = function() {
  var selectedMenu = $("#shipx-menu a[href='"+location.pathname+location.search+"']");
  if(location.pathname.includes('/ct/')){
    selectedMenu = $("#menu_li_ControlTower").find("a");
   } else if (location.pathname.startsWith('/service_order') ) {
     selectedMenu = $("#menu_li_Service-Orders").find("a");
  } else if (selectedMenu.length == 0 && 
      localStorage.getItem("selectedMenu") != null && 
      typeof localStorage.getItem("selectedMenu") != "undefined"){
      selectedMenu = $("#"+localStorage.getItem("selectedMenu")).find("a");
  }
  if (selectedMenu.length != 0){
    setMenuHighLight(selectedMenu);
  }
}

function setMenuHighLight(selectedMenu){
  var parent = selectedMenu.parent(),
      name = parent.attr("id").split("_"),
      parent_name;
      localStorage.setItem("selectedMenu", parent.attr("id"));
      if (name.length == 4){
        selectedMenu.parents().find("a:contains('"+name[name.length-2].replace('zzz','/').replace('-',' ')+"')").addClass("menu-active");
        selectedMenu.parents().find(".dropdown-menu a").removeClass("menu-active");
      }
      selectedMenu.addClass("menu-active");
}


var addClassForPhone = function(){
  if ($('#wrapper')['attr']('device-type') == "phone"){
    $(" input:text ").css("width", "");
    $("#map_div").css("width", "");
    $( "select" ).css("width", "");
    $( "span.button" ).each(function(i,e){
      if (typeof $(e).css("margin-right") != "undefined") {
        $(e).css("margin-right", "0");
      }
    });
    $( "form" ).each(function(i,e){
      if (typeof $(e).css("width") != "undefined") {
        $(e).css("width", "");
      }
    });
    $( "table" ).each(function(i,e){
      if (typeof $(e).css("width") != "undefined") {
        $(e).css("width", "");
      }
    });
    $( "input:text" ).addClass("form-control input-sm");
    $( "input:password" ).addClass("form-control input-sm");
    $( "input:file" ).addClass("form-control input-sm");
    $( "textarea" ).addClass("form-control input-sm");
    $( "select" ).addClass("form-control input-sm");
    $("table").each(function(index,el){
      if ($(el).hasClass("zebra") || $(el).hasClass("invisible_table") || $(el).hasClass("data")){
        if ($(el).parent().prop("tagName") == "DIV"){
          $(el).parent().addClass("table-responsive");
          if (typeof $(el).parent().css("width") != "undefined") {
            $(el).parent().css("width", "");
          }
        }
      }
    });
  } else {
    // nitin commented this to see what changes this will cause. Will fix accordingly. 
    //$( "input:text" ).removeClass("form-control input-sm");
    //$( "input:password" ).removeClass("form-control input-sm");    
    //$( "textarea" ).removeClass("form-control input-sm");
    //$( "input:file" ).removeClass("form-control input-sm");
    //$( "select" ).removeClass("form-control input-sm");
  }
}

function hideElement(){
  if ($('#wrapper')['attr']('device-type') == "phone"){
    $(".hide_for_phone").hide();
    $(".show_for_phone").show();
  } else {
    $(".hide_for_phone").show();
    $(".show_for_phone").hide();
  }
}

function resizeWindow() {
    var innerWidth = $(window)[0]['innerWidth'];
    if (innerWidth >= 768 && innerWidth <= 1024) {
        $('#wrapper')['attr']('device-type', 'tablet');
        $('#body-logged-out')['attr']('device-type', 'tablet');
        $('#body-inside')['attr']('device-type', 'tablet');
    } else {
        if (innerWidth < 768) {
            $('#wrapper')['attr']('device-type', 'phone');
            $('#body-inside')['attr']('device-type', 'phone');
            $('#body-logged-out')['attr']('device-type', 'phone');
        } else {
          $('#wrapper')['attr']('device-type', 'desktop');
          $('#body-inside')['attr']('device-type', 'desktop');
          $('#body-logged-out')['attr']('device-type', 'desktop');
        }
    };
    addClassForPhone();
    hideElement();
}

$("#nav-button-id").click(function(){
  var open = $(this).attr("aria-expanded");
  if (open == "true"){
    $(".overlay").css({"display":"none"});
  } else{
    $(".overlay").css({"display":"block"});
  }
});

$(".overlay").click(function(e){
  e.preventDefault();
  $("#nav-button-id").trigger("click");
});

$('.onlyNumber').keyup(function () { 
    this.value = this.value.replace(/[^0-9\.]/g,'');
});

$(document).ready(function(){
  highlight_selected_menu();
  resizeWindow();
  $(window)['resize'](resizeWindow);
  $('.dropdown-mouseover').hover(function(){ 
    $('.dropdown-toggle', this).trigger('click'); 
 
    $('.onlyNumber').keyup(function () { 
        this.value = this.value.replace(/[^0-9\.]/g,'');
    });
  });
});
