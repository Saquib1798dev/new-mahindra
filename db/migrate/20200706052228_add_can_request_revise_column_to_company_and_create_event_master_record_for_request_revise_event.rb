class AddCanRequestReviseColumnToCompanyAndCreateEventMasterRecordForRequestReviseEvent < ActiveRecord::Migration
  def up
  	add_column :companies, :can_request_revise, :boolean, default: false unless column_exists?(:companies, :can_request_revise)
  	unless EventMasterRecord.where(name: "REQUEST_REVISE", entity_type: "Invoice").present?
  		EventMasterRecord.create(name: "REQUEST_REVISE", entity_type: "Invoice", is_selectable_from_ui: false)
  	end
  end

  def down
  	remove_column :companies, :can_request_revise if column_exists?(:companies, :can_request_revise)
  	EventMasterRecord.where(name: "REQUEST_REVISE", entity_type: "Invoice").delete_all
  end
end
