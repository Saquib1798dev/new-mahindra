class AddPrivilegeClassificationToCompanyPrivilegeAsPerName < ActiveRecord::Migration
  def up
  	#Adding Privilege Classification to Company Privilege as per name
    CompanyPrivilege.where(name: ["book_consignment", "create_consignment", "send_message_to_c", "send_message_to_sp", "view_consignments", "record_delivery", "procure_against_consignment", "create_consignment_from_challan", "procure_against_delivered_consignments", "record_events", "record_pick", "record_internal_consignment", "record_turbo_consignment", "edit_hold", "generate_package_labels", "book_turbo_consignment", "book_turbo_outsourced_consignment", "cancel_consignment", "book_turbo_outsourced_manual_consignment", "edit_consignment_after_dispatch", "edit_eta"]).update_all(privilege_classification: 'Consignments')
    CompanyPrivilege.where(name: ["view_inventory", "adjust_inventory"]).update_all(privilege_classification: 'Inventory')
    CompanyPrivilege.where(name: ["display_response_price", "create_pickup_request", "reassign_transporter", "create_consignment_from_request", "view_initiated_quotes", "view_received_quotes", "view_pickup_requests", "can_cancel_requests", "create_multiple_requests", "procure_against_request"]).update_all(privilege_classification: 'Pick up Request')
  	CompanyPrivilege.where(name: ["edit_charges", "view_charges", "view_customer_invoices", "view_vendor_invoices", "view_mediated_invoices", "view_procurement_charges", "edit_procurement_charges"]).update_all(privilege_classification: 'Freight Billing')
  	CompanyPrivilege.where(name: ["manage_manifests", "view_planner", "procure_against_manifest"]).update_all(privilege_classification: 'Manifests')
  	CompanyPrivilege.where(name: ["unload_trailer_by_package_scan_on_handheld", "load_trailer_by_package_scan_on_handheld", "record_pickup_on_handheld", "record_delivery_on_handheld", "scan_delivery_on_handheld", "record_secondary_on_handheld", "load_trailer_on_handheld", "unload_trailer_on_handheld"]).update_all(privilege_classification: 'Mobile - Browser')
  	CompanyPrivilege.where(name: ["manage_rfp", "view_initiated_rfps", "view_received_rfps"]).update_all(privilege_classification: 'RFP')
  	CompanyPrivilege.where(name: ["shipment_and_delivery_detail_report", "delivery_summary_report", "shipment_summary_report", "vendor_payment_report", "procurement_efficiency_report", "request_status_report", "monthly_target_report", "inventory_report", "inventory_audit_report", "empty_locations_report", "on_time_delivery_report", "service_provider_delivery_performance_report", "customer_delivery_performance_report", "consignment_status_report"]).update_all(privilege_classification: 'Reports')
  	CompanyPrivilege.where(name: ["manage_vehicle_availabilities", "manage_attached_vehicles", "manage_vehicles"]).update_all(privilege_classification: 'Vehicles')
  end

  def down
  end
end
