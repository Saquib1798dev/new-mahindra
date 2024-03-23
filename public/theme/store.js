var modify_navigation = function() {
  $book = $('#mini-nav a:contains("Bookings")').closest('li');
  $del = $('#mini-nav a:contains("Deliveries")').closest('li');
  $inv = $('#mini-nav a:contains("Inventory")').closest('li');

  if ( $book.length > 0 && $inv.length > 0 ) {
    $inv.after($book);
  }

  $book.html(function(index, html) {
    return html.replace(/Bookings/g, "Outbound");
  });

  $del.html(function(index, html) {
    return html.replace(/Deliveries/g, "Inbound");
  });

  $('h2:contains("Deliveries")').html(function(index, html) {
    return html.replace(/Deliveries/g, "Consignments");
  });

};

var modify_consignment_detail = function() {
  $('h4:contains("Consignment Contents")').closest('div.primary').find('table > tbody > tr').find('td:gt(0)').hide();
  $('td:contains("Door Pickup")').closest('tr').hide();
  $('td:contains("Door Delivery")').closest('tr').hide();
  $('td:contains("Parent Consignment #")').closest('tr').hide();

  $('td:contains("LR")').html(function(index, html) {
    return html.replace(/LR/g, "Consignment");
  });
};

var modify_inventory_reference = function() {
  $('.inv_ref_label').html(function(index, html) {
    return html.replace(/\bReference\b/, "LPN");
  });
};

var find_td = function($row, index) {
  return $row.find('td:eq(' + index + ')');
}

var find_th = function($headrow, index) {
  return $headrow.find('th:eq(' + index + ')');
}

var find_headers = function($table, column_names) {
  var $headrow = $table.find('thead > tr');
  var headers = {};
  $.each(column_names, function() {
    headers[this] = $headrow.find('th:contains("' + this + '")');
  });
  return headers;
};

var find_indexes = function($table, column_names) {
  var indexes = {};
  $.each(find_headers($table, column_names), function(key, value) {
    indexes[key] = value.index();
  });
  return indexes;
}

var hide_columns = function($table, column_names) {
  var $datarows = $table.find('tbody > tr');
  $.each(find_headers($table, column_names), function(key, $header) {
    if ($header && $header.index() >= 0) {
      $header.hide();
      find_td($datarows, $header.index()).hide();
    }
  });
};

var getCity = function(facility_name) {
  return (facility_name || "").split("],").slice(-1).pop().trim();
};

var addCity = function($row, indexes, facility_column, company_column) {
  if (indexes[facility_column] < 0 || indexes[company_column] < 0) return;
  
  var $company_td = find_td($row, indexes[company_column]);
  if ($company_td.index() >= 0 ) {
    $company_td.html(function(index, html) {
      return html + ", " + getCity(find_td($row, indexes[facility_column]).html());
    });
  }

};

var addCities = function($consignment_table) {
  var indexes = find_indexes($consignment_table, ["Origin", "Destination", "Consignor", "Consignee"]);

  $consignment_table.find('tbody > tr').each(function() {
    addCity($(this), indexes, "Origin", "Consignor");
    addCity($(this), indexes, "Destination", "Consignee");
  });

};


var modify_consignment_table = function() {
  var $consignment_table = $('#consignment_table');
  hide_columns($consignment_table, ["Requested By", "Origin", "Destination"]);
  addCities($consignment_table);
}

var replace_all = function replace_all () {
  modify_navigation();
  modify_consignment_detail();
  modify_inventory_reference();
  modify_consignment_table();
};


var replace_facebox = function replace_facebox() {
  /* place holder */
};

$(document).ready(replace_all);
$(document).bind('reveal.facebox', replace_facebox);
