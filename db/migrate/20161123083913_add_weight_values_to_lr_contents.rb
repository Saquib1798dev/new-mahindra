class AddWeightValuesToLrContents < ActiveRecord::Migration
  def self.up
    add_column :lr_contents, :weight_input, :decimal, :precision => 12, :scale => 3
    add_column :lr_contents, :weight_measure, :string
    add_column :lr_contents, :volumetric_weight_input, :decimal, :precision => 12, :scale => 3
    add_column :lr_contents, :volumetric_weight_input_measure, :string
  end

  def self.down
    remove_column :lr_contents, :weight_input
    remove_column :lr_contents, :weight_measure
    remove_column :lr_contents, :volumetric_weight_input
    remove_column :lr_contents, :volumetric_weight_input_measure
  end
end
