class CreateLanes < ActiveRecord::Migration
  def self.up
    create_table :lanes do |t|
      t.string :name
      t.column :service_provider_id, :integer
      t.column :origin_coordinate_id , :integer
      t.column :destination_coordinate_id ,:integer
      t.timestamps
    end
    rescue Exception =>e 
    begin 
      puts e.message
      puts e.backtrace.inspect
      self.down 
      raise e
    end
  end

  def self.down
    drop_table :lanes
    rescue Exception =>e
      nil
  end
end
