class AddNewColumnVendorAdditionalExpenseToRevisionRequest < ActiveRecord::Migration
  def up
    add_column :revision_request_headers, :requested_for_id, :integer, default: nil unless column_exists?(:revision_request_headers, :requested_for_id)
    add_column :revision_request_headers, :requested_for_type, :string, :limit => 25 unless column_exists?(:revision_request_headers, :requested_for_type)
    add_column :revision_request_details, :requested_for_field_id, :integer, default: nil unless column_exists?(:revision_request_details, :requested_for_field_id)
  end

  def down
    remove_column :revision_request_headers, :requested_for_id if column_exists?(:revision_request_headers, :requested_for_id)
    remove_column :revision_request_headers, :requested_for_type if column_exists?(:revision_request_headers, :requested_for_type)
    remove_column :revision_request_details, :requested_for_field_id if column_exists?(:revision_request_details, :requested_for_field_id)
  end
end
