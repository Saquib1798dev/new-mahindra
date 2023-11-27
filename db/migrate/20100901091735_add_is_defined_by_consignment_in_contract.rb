class AddIsDefinedByConsignmentInContract < ActiveRecord::Migration
  def self.up
    add_column :contracts, :is_defined_by_consignment, :boolean
    Contract.transaction do
      Contract.all.each do |c|
        c.update_attribute(:is_defined_by_consignment, !c.is_for_full_load?)
      end
    end
  end

  def self.down
    remove_column :contracts, :is_defined_by_consignment
  end
end
