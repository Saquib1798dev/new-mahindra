class AddServiceTaxToServices < ActiveRecord::Migration
  def up
    add_column :services, :effective_start1, :date , :default=>nil
    add_column :services, :applicable_service_tax_rate1, :float , :default=>0

    add_column :services, :effective_start2,   :date , :default=>nil
    add_column :services, :applicable_service_tax_rate2, :float , :default=>0
  end
  def down
    remove_column :services, :applicable_service_tax_rate1
    remove_column :services, :applicable_service_tax_rate2
    remove_column :services, :effective_start1
    remove_column :services, :effective_start2
  end
end
