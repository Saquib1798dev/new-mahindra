function taken_pod()
{
  pic_name = $('#fileToUpload').val();
  if(pic_name.length > 0) {
  $('#show-pod').css("display", "block");
}
}


//This common part to fetch the unacceptable lists
function find_unacceptable_values(entries) {
  var unacceptables = [];
  $(entries).each(function(){
    var tr_elem = $(this);
    var acceptable_str = tr_elem.find('td.acceptable_values > input').val() || '' ;
    var acceptable_values = acceptable_str.split(",").map($.trim).filter(function(s){ return s.length > 0});
    if (acceptable_values.length <= 0 ) {
      return;
    }
    var selected_value = tr_elem.find('td.option_types > input[type="radio"]:checked').val();
    if (!acceptable_values.includes(selected_value.trim())) {
      var question = tr_elem.find('td.questions').text();
      unacceptables.push({question: question, selected_value: selected_value});
    }
  });
  return unacceptables;
}