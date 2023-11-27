class AddAdvanceHireToResponseAndTo < ActiveRecord::Migration
  def self.up
    add_column :responses, :advance_hire_percentage, :decimal, :precision=>12, :scale=>3
    add_column :transport_orders, :advance_hire_percentage, :decimal, :precision=>12, :scale=>3
  end

  def self.down
    remove_column :responses, :advance_hire_percentage
    remove_column :transport_orders, :advance_hire_percentage
  end
end
