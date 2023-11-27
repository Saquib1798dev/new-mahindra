class AddNewColumnToService < ActiveRecord::Migration
  def up
    add_column :services, :igst_applicable, :boolean, default: true unless column_exists?(:services, :igst_applicable)
  end

  def down
    remove_column :services, :igst_applicable if column_exists?(:services, :igst_applicable)
  end
end
