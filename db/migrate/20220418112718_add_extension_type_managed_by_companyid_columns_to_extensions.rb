class AddExtensionTypeManagedByCompanyidColumnsToExtensions < ActiveRecord::Migration
  def up
    add_column :extensions, :extension_point_type, :string unless column_exists?(:extensions, :extension_point_type)
    add_column :extensions, :managed_by_company_id, :integer unless column_exists?(:extensions, :managed_by_company_id)
    migrate_extensions_data
  end

  def down
    remove_column :extensions, :extension_point_type if column_exists?(:extensions, :extension_point_type)
    remove_column :extensions, :managed_by_company_id if column_exists?(:extensions, :managed_by_company_id)
  end

  def migrate_extensions_data
    specified_name_extensions = ['additonal_ref_after_save','validate_challan_on_create','validate_challan_on_update','filter_contract_on_rate',
                                'validate_company_on_create','validate_company_on_update','eway_bill_processing_required','auto_assignment_task_on_create',
                                'validate_event_on_create','validate_ewb_data','validate_facility_on_create','validate_facility_on_update',
                                'fetch_custom_print_xml','invoice_request_revise','validate_invoice_on_submit','extended_transit_points',
                                'after_lr_delivery','lr_after_create','validate_lr_on_create','validate_lr_on_update','validate_record_location_creation',
                                'validate_manifest_on_create','validate_manifest_on_update','validate_while_recording_payment','provision_detail_post_data',
                                'provision_header_extended_post_data','after_quote_creation','validate_pickup_request_on_create','rating_external_lane_match',
                                'rating_rule_custom_rateable_units','validate_region_on_create','validate_region_on_update','validate_region_details_on_create',
                                'after_request_booking','validate_service_order_on_complete','validate_service_order_on_create','validate_service_order_on_update',
                                'transport_order_close_provision','transport_order_manage_provision','transport_order_revise_provision',
                                'transport_order_extension_after_update','transport_order_create_provision','filter_manifests_for_user']

    extended_properties = ['docket_generation_extended_properties','challan_analytics_refs','challan_track_driver_location','consignment_invoice_analytics_refs',
            'invoice_extended_properties','einvoice_extended_properties','lr_extended_properties','lr_analytics_refs','eta_recomputation',
            'eta_base_date_extended_properties','manifest_extended_properties','eta_recomputation','market_vehicle_first_auth_extended_properties',
            'market_vehicle_extended_properties','reconcile_detail_extended_properties','rating_extended_properties','sso_extended_properties',
            'rating_extended_properties','provision_extended_properties','invoice_details_analytics_refs']


    emrl = EventMasterRecord.where('notification_master_record_id is not null').all
    event_notifiers  = EventNotificationSubscription::COMPANY_ROLE_TYPES.map{|cr| emrl.map{|em| em.notification_master_record.try(:template_base_name, cr)}}.flatten

    interface_mapping = []
    shipx_customer_hash = {}

    Extension.all.each do |e|
      next if e.extension_point_type.present? && e.managed_by_company_id.present?
      extension_point_type = if specified_name_extensions.include?(e.extension_point)
                               "Specific"
                             elsif extended_properties.include?(e.extension_point)
                               "Property Extension"
                             elsif event_notifiers.include?(e.extension_point)
                               "Notification"
                             else
                               "Interface Mapping"
                             end
  
      shipx_customer_hash[e.company_id] = e.company_id.presence && Company.find_by_id(e.company_id)&.shipx_customer&.id if shipx_customer_hash[e.company_id].blank?

      e.assign_attributes(extension_point_type: extension_point_type, managed_by_company_id: shipx_customer_hash[e.company_id])
      e.save(validate: false)
    end
  end

end
