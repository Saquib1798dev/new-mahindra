class AddPermitNumberToLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :permit_number, :string
  end

  def self.down
    remove_column :lrs, :permit_number
  end
end
