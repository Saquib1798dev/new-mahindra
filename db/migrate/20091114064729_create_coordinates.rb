class CreateCoordinates < ActiveRecord::Migration
  def self.up
    remove_column :cities, :lat
    remove_column :cities, :lng
    add_column :cities, :coordinate_id , :integer
    
    create_table :coordinates do |t|
      t.column :address_line1, :string, :limit => 60
      t.column :address_line2, :string, :limit => 60
      t.column :address_line3, :string, :limit => 60
      t.column :city, :string, :limit => 20
      t.column :state, :string, :limit => 20
      t.column :pin, :string, :limit => 8
      t.column :lat, :decimal, :precision=>10, :scale=>8
      t.column :lng, :decimal, :precision=>10, :scale=>8
    end

    # Now, using polymorphic relationship with coordinates. Not required.
    #list_cities = City.all()
    #list_cities.each do |c|
    #  c.save! # Just load point database.
    #end
    
    rescue Exception => e 
    begin
      puts e.message
      puts e.backtrace.inspect
      self.down 
      raise e
    end
  end

  def self.down
    add_column :cities, :lat, :decimal, :limit => 8
    add_column :cities, :lng, :decimal, :limit => 8
    remove_column :cities, :coordinate_id
    drop_table :coordinates
    rescue Exception =>e
      nil
  end
end
