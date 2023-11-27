class MakeExtensionPointTypeAsCategorycodeType < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.find_by_category("Extension Point Type")
    cct_1 = CategoryCodeType.create(category: "Extension Point Type", managed_by_shipx_customer: false) unless cct_1.present?

    CategoryCode.where(category: "Extension Point Type").delete_all
    CategoryCode.create(name: "Specific", category: "Extension Point Type")
    CategoryCode.create(name: "Property Extension", category: "Extension Point Type")
    CategoryCode.create(name: "Notifier", category: "Extension Point Type")
    CategoryCode.create(name: "Interface Mapping", category: "Extension Point Type")

    cct_2 = CategoryCodeType.find_by_category("Extension Point")
    cct_2 = CategoryCodeType.create(category: "Extension Point", managed_by_shipx_customer: false, reference_1_desc: "Extension Point Type", reference_1_type: CategoryCode::TYPE_CATEGORY, reference_2_desc: "Eligible Roles") unless cct_2.present?

    CategoryCode.where(category: "Extension Point").delete_all

    # creating categorycode for roles.
    role_shipper_service_provider_specified_exts = ['validate_challan_on_create','validate_challan_on_update','filter_contract_on_rate','eway_bill_processing_required','validate_ewb_data','fetch_custom_print_xml','invoice_request_revise','validate_invoice_on_submit','extended_transit_points','after_lr_delivery','lr_after_create','validate_lr_on_create','validate_lr_on_update','validate_record_location_creation','validate_manifest_on_create','validate_manifest_on_update','validate_while_recording_payment','rating_external_lane_match','rating_rule_custom_rateable_units','transport_order_close_provision','transport_order_manage_provision','transport_order_revise_provision','transport_order_extension_after_update','transport_order_create_provision']
    role_shipper_service_provider_company_specified_exts = ['additonal_ref_after_save', 'auto_assignment_task_on_create']
    role_company_specified_exts = ['validate_company_on_create','validate_company_on_update','validate_facility_on_create','validate_facility_on_update','provision_header_extended_post_data','filter_manifests_for_user']
    #  below is  role shipper,service_provider,company,delivery_challan_service_provider in specified extension
    role_specified_exts_4 = 'validate_event_on_create'
    role_service_provide_specified_exts = ['provision_detail_post_data','validate_region_on_create','validate_region_on_update','validate_region_details_on_create']
    # below list for role 'shipper, service_provider, consignor, consignee, creator' in specfied extension
    role_specified_exts_5 = ['after_quote_creation','validate_pickup_request_on_create','after_request_booking']
    role_company_service_provider = ['validate_service_order_on_complete','validate_service_order_on_create','validate_service_order_on_update']

    role_shipper_service_provider_specified_exts.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider")
    end

    role_shipper_service_provider_company_specified_exts.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider, company")
    end

    role_company_specified_exts.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "company")
    end
    
    CategoryCode.create(name: role_specified_exts_4, category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider, company, delivery_challan_service_provider")
  

    role_service_provide_specified_exts.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "service_provider")
    end

    role_specified_exts_5.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "shipper, service_provider, consignor, consignee, creator")
    end

    role_company_service_provider.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Specific", reference_2: "company, service_provider")
    end
    

    # role for extended property
    role_company_exted_prpty = "docket_generation_extended_properties"
    role_shipper_serv_provider_exted_prpty=['challan_analytics_refs','challan_track_driver_location','consignment_invoice_analytics_refs','lr_extended_properties','lr_analytics_refs','eta_recomputation','eta_base_date_extended_properties','manifest_extended_properties','eta_recomputation']
    role_shipper_vendor_exted_prpty = ['invoice_extended_properties', 'einvoice_extended_properties']
    role_servc_provider_exted_prpty = ['market_vehicle_first_auth_extended_properties', 'market_vehicle_extended_properties']
    role_customer_vendor_exted_prpty = 'reconcile_detail_extended_properties'
    role_cmpny_servc_provider_exted_prpty ='sso_extended_properties'
    role_shipper_serve_provider_exted_prpty = ['provision_extended_properties', 'invoice_details_analytics_refs']

    CategoryCode.create(name: role_company_exted_prpty, category: "Extension Point", reference_1: "Property Extension", reference_2: "company")

    role_shipper_serv_provider_exted_prpty.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper, service_provider")
    end

    role_shipper_vendor_exted_prpty.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper, vendor")
    end

    role_servc_provider_exted_prpty.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Property Extension", reference_2: "service_provider")
    end

    CategoryCode.create(name: role_customer_vendor_exted_prpty, category: "Extension Point", reference_1: "Property Extension", reference_2: "customer, vendor")
    CategoryCode.create(name: role_cmpny_servc_provider_exted_prpty, category: "Extension Point", reference_1: "Property Extension", reference_2: "company,service_provider")

    role_shipper_serve_provider_exted_prpty.each do |exts_name|
      CategoryCode.create(name: exts_name, category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper,service_provider")
    end
  end

  def down
    CategoryCodeType.where(category: ["Extension Point Type", "Extension Point"]).delete_all
    CategoryCode.where(category: ["Extension Point Type", "Extension Point"]).delete_all
  end
end
