class CreateCompanyPrivileges < ActiveRecord::Migration
  def self.up
    create_table  :company_privileges do |t|
      t.string    :name
      t.string    :description, :limit => 400
      t.timestamps
    end
    add_index     :company_privileges, [:name]
  end

  def self.down
    remove_index  :company_privileges, [:name]
    drop_table    :company_privileges
  end
end
