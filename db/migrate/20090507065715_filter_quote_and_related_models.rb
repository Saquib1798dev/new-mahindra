class FilterQuoteAndRelatedModels < ActiveRecord::Migration
  def self.up
    add_column :quotes, :cargo_class, :string
    add_column :quotes, :volumetric_weight, :float
    add_column :quotes, :pickup_pin_code_id, :integer
    add_column :quotes, :drop_pin_code_id, :integer

    remove_column :quotes, :origin_nearest_airport
    remove_column :quotes, :destination_nearest_airport
    remove_column :quotes, :origin_nearest_seaport
    remove_column :quotes, :destination_nearest_seaport

    remove_column :consignment_contents, :weight
    remove_column :consignment_contents, :weight_measure
    remove_column :consignment_contents, :weight_of_each_package
  end

  def self.down
    remove_column :quotes, :cargo_class
    remove_column :quotes, :volumetric_weight
    remove_column :quotes, :pickup_pin_code_id
    remove_column :quotes, :drop_pin_code_id

    add_column :quotes, :origin_nearest_airport, :string
    add_column :quotes, :destination_nearest_airport, :string
    add_column :quotes, :origin_nearest_seaport, :string
    add_column :quotes, :destination_nearest_seaport, :string

    add_column :consignment_contents, :weight, :string
    add_column :consignment_contents, :weight_measure, :string
    add_column :consignment_contents, :weight_of_each_package, :float
  end
end
