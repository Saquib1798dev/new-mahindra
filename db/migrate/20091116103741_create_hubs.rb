class CreateHubs < ActiveRecord::Migration
  def self.up
    create_table :hubs do |t|
      t.string :name
      t.integer :coordinate_id
      t.timestamps
    end
    rescue Exception=>e 
    begin
      self.down 
      raise e
    end
  end

  def self.down
    drop_table :hubs
    rescue Exception=>e 
    begin
      nil
    end
  end
end
