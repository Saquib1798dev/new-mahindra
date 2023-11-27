class CreateCompanies < ActiveRecord::Migration
  def self.up
    create_table :companies do |t|
      t.string :name, :limit => 40
      t.boolean :is_consigner
      t.boolean :is_consignee
      t.boolean :is_transporter

      t.timestamps
    end
  end

  def self.down
    drop_table :companies
  end
end
