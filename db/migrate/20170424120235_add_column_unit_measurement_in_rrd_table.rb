class AddColumnUnitMeasurementInRrdTable < ActiveRecord::Migration
  def self.up
  	add_column :revision_request_details, :current_unit_measure, :string, :length => 25
  	add_column :revision_request_details, :requested_unit_measure, :string, :length => 25
  end

  def self.down
  	remove_column :revision_request_details, :current_unit_measure
  	remove_column :revision_request_details, :requested_unit_measure
  end
end
