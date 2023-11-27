class CreateContracts < ActiveRecord::Migration
  def self.up
    create_table :contracts do |t|
      t.column :contract_number, :string
      t.column :validity_start_date, :datetime
      t.column :validity_end_date, :datetime
      t.column :notes, :text
      t.column :transporter_id, :integer
      t.column :owner_company_id, :integer

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :contracts
  end
end
