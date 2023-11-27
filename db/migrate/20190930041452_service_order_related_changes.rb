class ServiceOrderRelatedChanges < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "CancelationReasonCodeForServiceOrder", managed_by_shipx_customer: true) if CategoryCodeType.find_by_category("CancelationReasonCodeForServiceOrder").blank?
    CategoryCode.create(name: "Duplicate Entry" , category: "CancelationReasonCodeForServiceOrder" ) if CategoryCode.where(name: "Duplicate Entry", category: "CancelationReasonCodeForServiceOrder").blank?
    add_column :supplementary_service_orders, :cancelation_reason, :string, limit: 50 unless column_exists?(:supplementary_service_orders, :cancelation_reason)
    [1, 2, 3, 4, 5].each { |i| add_column :provided_services, "label_for_ref_#{i.to_s}".to_sym, :string, limit: 50 unless column_exists?(:provided_services, "label_for_ref_#{i.to_s}".to_sym) } 
    add_column :provided_services, :applicable_date_mandatory, :boolean unless column_exists?(:provided_services, :applicable_date_mandatory)
    add_column :supplementary_service_orders, :notes,   :string, limit: 200 unless column_exists?(:supplementary_service_orders, :notes)
  end

  def down
    CategoryCodeType.find_by_category("CancelationReasonCodeForServiceOrder").destroy if CategoryCodeType.find_by_category("CancelationReasonCodeForServiceOrder").present?
    remove_column :supplementary_service_orders, :cancelation_reason if column_exists?(:supplementary_service_orders, :cancelation_reason)
    [1, 2, 3, 4, 5].each { |i| remove_column :provided_services, "label_for_ref_#{i.to_s}".to_sym if column_exists?(:provided_services, "label_for_ref_#{i.to_s}".to_sym) } 
    remove_column :provided_services, :applicable_date_mandatory if column_exists?(:provided_services, :applicable_date_mandatory)
    remove_column :supplementary_service_orders, :notes if column_exists?(:supplementary_service_orders, :notes)

  end
end
