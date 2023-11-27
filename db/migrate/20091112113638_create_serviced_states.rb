class CreateServicedStates < ActiveRecord::Migration
  def self.up
    create_table :serviced_states do |t|
      t.column :service_provider_id, :integer
      t.column :state_id, :integer
      t.column :service_type, :string, :limit => 20
    end
  end

  def self.down
    drop_table :serviced_states
  end
end
