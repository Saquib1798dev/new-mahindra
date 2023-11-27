class LaneServiceImport < BaseImport
  FIELDS = { 'id'         				=> {:mandatory => true, :title=>'LaneServiceIds'},
  					 'import_transit_uom'	=> {:title=>'TransitUom'},
  					 'import_transit'			=> {:title=>'Transit'},
		         'transit_days'   		=> {modifier: proc{|i,x,v| v['import_transit_uom'] == 'Days' ? v['import_transit'] : nil}},
		         'transit_hours'  		=> {modifier: proc{|i,x,v| v['import_transit_uom'] == 'Hours' ? v['import_transit'] : nil}},
		         'delete_via_import'	=> {title: 'Delete', type: :boolean}
		        }

  CONFIG = { model: LaneService, type: :transaction, save_method: :update_or_delete_lane_service }

end
