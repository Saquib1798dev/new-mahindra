class CreateOceanBillOfLadings < ActiveRecord::Migration
  def self.up
    create_table :ocean_bill_of_ladings do |t|

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :ocean_bill_of_ladings
  end
end
