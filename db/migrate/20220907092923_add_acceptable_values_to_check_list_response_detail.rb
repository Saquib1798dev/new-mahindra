class AddAcceptableValuesToCheckListResponseDetail < ActiveRecord::Migration
  def change
    add_column :check_list_header_details, :acceptable_values, :string unless column_exists?(:check_list_header_details, :acceptable_values)
  end
end