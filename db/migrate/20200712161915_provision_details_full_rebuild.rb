class ProvisionDetailsFullRebuild < ActiveRecord::Migration
  def change
    if ActiveRecord::Base.connection.table_exists? :provision_details
      drop_table :provision_details
      create_table :provision_details do |t|
        t.column :type,                     :string, :limit => 60
        t.column :status,                   :string, :limit => 30
        t.column :provision_period_id,      :integer
        t.column :contract_id,              :integer
        t.column :linked_detail_id,         :integer
        t.column :transport_order_id,       :integer
        t.column :transport_order_number,   :string,  :limit => 60
        t.column :charges,                  :text
        t.column :transaction_date,         :datetime
        t.column :provision_date,           :datetime
        t.column :ref1,                     :string
        t.column :ref2,                     :string
        t.column :ref3,                     :string
        t.column :ref4,                     :string
        t.column :ref5,                     :string
        t.column :ref6,                     :string
        t.timestamps
      end
      add_index :provision_details, :provision_period_id
      add_index :provision_details, [:type, :status]
      add_index :provision_details, :transport_order_id
    end
    unless column_exists?(:provision_periods, :total_revenue)
      add_column :provision_periods, :total_revenue, :decimal, :precision => 12, :scale => 3
    end
    unless column_exists?(:provision_periods, :total_cost)
      add_column :provision_periods, :total_cost, :decimal, :precision => 12, :scale => 3
    end
    unless column_exists?(:provision_periods, :ref1)
      add_column :provision_periods, :ref1, :string
    end
    unless column_exists?(:provision_periods, :ref2)
      add_column :provision_periods, :ref2, :string
    end
    unless column_exists?(:provision_periods, :ref2)
      add_column :provision_periods, :ref3, :string
    end
  end
end
