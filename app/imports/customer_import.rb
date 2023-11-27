class CustomerImport < BaseImport
  FIELDS = { 'name'                  => {:mandatory=>true, :title=>'company_name', :primary=>true},
             'code'                  => {:title=>'company_code', :primary => true, :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'company_group'         => {title: 'company_group'},
             'company_type'          => {title: 'company_type'},
             'frequency_of_shipping' => {:modfier=>proc{|x,f,v| 'Occasionally'}},
             'facility_name'         => {:submodel=>'facilities', :cname=>'name', :modified=>proc{|i,x,v| i||'Corporate Office'}},
             'facility_code'         => {:submodel=>'facilities', :modifier =>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'address_line1'         => {:submodel=>'facilities', :title=>'address_line_1'},
             'address_line2'         => {:submodel=>'facilities', :title=>'address_line_2'},
             'address_line3'         => {:submodel=>'facilities', :title=>'address_line_3'},
             'city'                  => {:submodel=>'facilities', :mandatory=>true},
             'state'                 => {:submodel=>'facilities', :mandatory=>true},
             'pin'                   => {:submodel=>'facilities', :mandatory=>true, :modifier=>proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'phone'                 => {:submodel=>'facilities', :title => 'phone', :modifier=>proc{|i,x,v| i.normalize_phone(x)}},
             'is_primary'            => {:submodel=>'facilities', :modifier=>proc{|i,x,v| true}},
             'is_ship_from_address'  => {:submodel=>'facilities', :title=>'ship_from', type: :boolean},
             'is_ship_to_address'    => {:submodel=>'facilities', :title=>'ship_to', type: :boolean},
             'facility_payment_terms'=> {:submodel=>'facilities', :cname=>'payment_terms'},
             'remove_facility_holds'  => {:title=>'remove_facility_holds'},
             'facility_holds'         => {:title=>'facility_holds'},
             'company_holds'          => {:title => "company_holds"},
             'remove_company_holds'   => {:title => "remove_company_holds"},
             'user_name'             => {:submodel=>'facilities/users', :cname=>'name'},
             'mobile_number'         => {:submodel=>'facilities/users', :title=>'user_mobile_number', :modifier=>proc{|i,x,v| i.normalize_phone(x)}},
             'user_email'            => {:submodel=>'facilities/users'},
             'primary_vendor'        => {:submodel=>'vendor_relationships|1', :cname=>'vendor_id', :modifier=>proc{|i,x,v| i.shipper_id.blank? ? i.creator_company_id : i.shipper_id}},
             'primary_vendor_type'   => {:submodel=>'vendor_relationships|1', :cname=>'is_primary_customer', :modifier=>proc{|i,x,v| true}},
             'secondary_vendor'      => {:submodel=>'vendor_relationships|2', :cname=>'vendor_id', :modifier=>proc{|i,x,v| i.shipper_id.blank? ? '' : i.creator_company_id}},
             'secondary_vendor_type' => {:submodel=>'vendor_relationships|2', :cname=>'is_primary_customer', :modifier=>proc{|i,x,v| false}},
             'attr_lat'              => {:submodel=>'facilities', :title=>'latitude'},
             'attr_lng'              => {:submodel=>'facilities', :title=>'longitude'},
             'facility_ref1'         => {:submodel=>'facilities', :title=>'facility_ref1'},
             'facility_ref2'         => {:submodel=>'facilities', :title=>'facility_ref2'},
             'facility_ref3'         => {:submodel=>'facilities', :title=>'facility_ref3'},
             'company_ref1'          => {:submodel=>'facilities', :title=>'company_ref1'},
             'company_ref2'          => {:submodel=>'facilities', :title=>'company_ref2'},
             'company_ref3'          => {:submodel=>'facilities', :title=>'company_ref3'},
             'is_invoice_facility'   => {:submodel=>'facilities', :title=>'facility_for_invoice',type: :boolean},
             'inventory_facility_id' => {:submodel=>'facilities', :title=>'service_provider_facility_code'},
             'parent_facility_id'    => {:submodel=>'facilities', :title=>'parent_facility_code'},
             'area_office_facility_id' => {:submodel=>'facilities', :title=>'area_office_code'},
             'regional_office_facility_id' => {:submodel=>'facilities', :title=>'regional_office_code'},
             'subscribed_truck_categories' => {:title=>'all_trucks'},
             'no_of_services'              => {:modifier=>proc{ |i,x,v| v["provided_service_options"].present? ? v["provided_service_options"].split(', ').compact.size : nil}},
             'provided_service_options'    => {:title=>'service',:modifier=>proc{ |i,x,v|  i.service_options_by_name(x) }},
             'serviced_states'             => {:title=>'all_states'},
             'tin'                   => {:submodel=>'facilities', :title=>'pan_number'},
             'gst_no'                => {:submodel=>'facilities', :title=>'gst_number'},
             'facility_category'     => {:submodel=>'facilities', :title=>'facility_category'},
             'track_inventory'       => {:submodel=>'facilities', :title=>'track_inventory_at_this_branch'},
             'track_inventory_by_location'         => {:submodel=>'facilities', :title=>'track_location_level_inventory'},
             'manual_gate_check_in_mandatory'      => {:submodel=>'facilities', :title=>'manual_gate_check_in_mandatory'},
             'manual_gate_check_out_mandatory'     => {:submodel=>'facilities', :title=>'manual_gate_check_out_mandatory'},
             'allow_vehicles_not_assigned_to_trip' => {:submodel=>'facilities', :title=>'allow_vehicles_not_assigned_to_trip'},
             'allow_users_to_reject_gate_check_in' => {:submodel=>'facilities', :title=>'allow_users_to_reject_gate_check_in'},
             'is_sez' => {:submodel=>'facilities', :title=>'sez'},
             'payment_terms'         => {:title=>'payment_terms'},
             'default_tds_percentage_id' => {:title => "Default Tds Percentage"}
           }
  CONFIG = { model: Shipper, type: :master, dbaction: :create_or_update}
            

      def service_options_by_name(options)
        return nil if options.blank?
        options.try(:split, ',').map{ |op| get_service_option(op.strip) }.flatten.compact.uniq.group_by(&:provided_service)
      end

      def get_service_option(code)
        return nil if code.blank?
        regExp = Regexp.new(Regexp.escape(sanitize_xlsx_str(code).to_s.strip.gsub(/\s+/, " ")).gsub(/\\ /, "\\s+"), true)
        _pso = provided_service_options.select{ |ps| ps.name.match(regExp) }
        _pso = provided_service_options.select{ |ps| ps.service_option_name.match(regExp) } if _pso.blank?
        _pso = _pso.select{|ps| ps.name.downcase == code.downcase} if _pso.size > 1
        _pso.size == 1 ? _pso.first : nil
      end

      private
      def provided_service_options
        return [] unless creator_company
        @provided_service_options ||= creator_company.all_provided_service_options.includes(service_option: :service)
        @provided_service_options = @provided_service_options.reject(&:is_disabled?)
      end
end
