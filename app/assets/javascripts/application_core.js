// Functions for core application


// Popup option is deprecated in Rails3.
/*
doing double popup with this
$(document).on('click', 'a[data-popup]', function(e) {
   window.open($(this).attr('href'));
   e.preventDefault();
});
*/

// autocomplete dropdown will have width same as field
$('input[data-autocomplete]').on('autocompleteopen', function(event, ui){ 
  var sourceWidth = $(event.currentTarget).width();
  if ($.isNumeric(sourceWidth)) {
    $('ul.ui-autocomplete').width(sourceWidth * 1.02);
  }
});

function getElementsByClassName(classname, node)
{
   if (node.getElementsByClassName)
        return node.getElementsByClassName(classname);
   else {
    var a = [];
    var re = new RegExp('\\b' + classname + '\\b');
    var els = node.getElementsByTagName("*");
    for(var i=0,j=els.length; i<j; i++)
    { if(re.test(els[i].className))
          a.push(els[i]);
    }
    return a;
   }
}

extract_name = function (value, className) {
  var result;
  //var elements = value.getElementsByClassName(className);
  //var elements = document.getElementsByClassName(className, value);
  var elements = getElementsByClassName(className, value);
  if (elements && elements.length == 1) {
     result = unescape(elements[0].innerHTML.replace('\&amp;', '\&'));
  }
  return $.trim(result);
};

is_valid_value = function(value) {
  if (value.className != 'selected'){
    return false;
  }
  else {
    return true;
 }
};

if($('#event_event_type') && $('#event_is_location_a_facility_false').is(':checked')) {
  $('#event_facility').hide();
  $('#event_other').show();
}

$.tablesorter.addParser({
  id: 'shipx-dd-mm-yyyy-parser',
  is: function(s) {
    return false;
  },
  format: function(s) {
     return $.tablesorter.formatFloat(myParseFloat(s.replace(/(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})/, "$3$2$1")));
  },
  type: 'numeric'
});

$.tablesorter.addParser({
  id: 'shipx-dd-month-yyyy-parser',
  is: function(s) {
    return false;
  },
  format: function(s) {
    return $.tablesorter.formatFloat(new Date(s).getTime());
  },
  type: 'numeric'
});


var add_ajax_spinner = function (selector, hide_element, spinner_id) {
  if (!spinner_id) {
    spinner_id = selector + "_spinner";
  }

  $(selector).on('ajax:beforeSend', function () {
    $(spinner_id).show();
    if (hide_element) $(selector).hide();
  });
  $(selector).on('ajax:complete', function () {
    $(spinner_id).hide();
    if (hide_element) $(selector).show();
  });
};

var switch_class = function (selector1, selector2, class_name) {
  $(selector1).addClass(class_name);
  $(selector2).removeClass(class_name);
};

var myParseFloat = function (str) {
  return $.isNumeric(str) ? parseFloat(str) : 0;
};

var covertToCFT = function (volume, volume_measure) {
  if(volume_measure == 'CBM') {
    return parseFloat((myParseFloat(volume) * 37.037).toFixed(3));
  } else if (volume_measure == "CUDM") {
    return parseFloat((myParseFloat(volume) * 37.037 / 1000.0).toFixed(3));
  } else {
    return myParseFloat(volume);
  };
};

$(document).ready(function(){
  $("form.laneForm .transitDays").each(function(){
    if($(this).val() != '' && $(this).val() == 0){
      $(this).next().removeAttr("readonly");
    } else {
      $(this).next().val('');
      $(this).next().attr("readonly", "readonly");
    }
  });

  $("form.laneForm").on("change", ".transitDays", function(){
    if($(this).val() == 0){
      $(this).next().removeAttr("readonly");
    } else {
      $(this).next().val('');
      $(this).next().attr("readonly", "readonly");
    }
  });
});

$(function() {
  $("ul.dropdown-menu [data-toggle='dropdown']").on("click", function(event) {
    $('.dropdown-submenu .show').removeClass("show");
    event.preventDefault();
    event.stopPropagation();

    $(this).siblings().toggleClass("show");

    if (!$(this).next().hasClass('show')) {
      $(this).parents('.dropdown-menu').first().find('.show').removeClass("show");
    }
    $(this).parents('li.nav-item.dropdown.show').on('hidden.bs.dropdown', function(e) {
      $('.dropdown-submenu .show').removeClass("show");
    });
  });
});
