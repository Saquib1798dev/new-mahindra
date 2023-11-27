class ChangeIsDefinedByConsignmentToString < ActiveRecord::Migration
  def up
    add_column :contracts, :defined_by, :string, default: "truck"
    Contract.all.each { |c|
      puts "Contract.id: #{c.id} is_defined_by_consignment:#{c.is_defined_by_consignment}"
      c.update_attribute(:defined_by, c.is_defined_by_consignment ? "consignment" : "truck")
    }
    remove_column :contracts, :is_defined_by_consignment
  end

  def down
    add_column :contracts, :is_defined_by_consignment, :boolean
    remove_column :contracts, :defined_by
  end
end
