class AddRelationshipWithCoordinates < ActiveRecord::Migration
  def self.up

    add_column :facilities,  :coordinate_id , :integer
    add_column :pin_codes,   :coordinate_id , :integer
    add_column :coordinates, :district , :string, :limit => 35
    add_column :quotes ,     :origin_coordinate_id , :integer
    add_column :quotes ,     :destination_coordinate_id , :integer

    # NOTE Now using polymorphic relationship, therefore commented.
    #list = Facility.all
    #list.each do |t|
    #  t.save! # Just load point database.
    #end

    # NOTE Data for PinCode can't be migrated this way, because it contains more than
    # 150K entries - Geocoder will fail. We will do this offline.
    #list = PinCode.all
    #list.each do |t|
    #  t.save! # Just load point database.
    #end
    
    # NOTE for old quotes - let's not do the migration here. We will do it
    # later. Hopefully this should not be required for old quotes.
    #list = Quote.all
    #list.each do |t|
    #  t.save! # Just load point database.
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
    remove_column :facilities, :coordinate_id
    remove_column :pin_codes, :coordinate_id
    remove_column :coordinates, :district
    remove_column :quotes, :origin_coordinate_id
    remove_column :quotes, :destination_coordinate_id
    rescue Exception =>e
      nil
  end
end
