class PrepareCoordinatesTableForPolymorphicRelationship < ActiveRecord::Migration
  def self.up
    add_column :coordinates, :coordinatable_id,   :integer
    add_column :coordinates, :coordinatable_type, :string, :limit => 100
    add_column :coordinates, :coordinatable_sub_type, :string, :limit => 50

    remove_column :quotes,     :origin_coordinate_id
    remove_column :quotes,     :destination_coordinate_id
    remove_column :pin_codes,  :coordinate_id
    remove_column :cities,     :coordinate_id
    remove_column :facilities, :coordinate_id
    remove_column :hubs,       :coordinate_id

    rescue Exception => e
    begin
      puts e.message
      puts e.backtrace.inspect
      self.down
      raise e
    end
  end

  def self.down
    remove_column :coordinates, :addressable_id
    remove_column :coordinates, :addressable_type
    remove_column :coordinates, :coordinatable_sub_type

    add_column :quotes,     :origin_coordinate_id, :integer
    add_column :quotes,     :destination_coordinate_id, :integer
    add_column :pin_codes,  :coordinate_id, :integer
    add_column :cities,     :coordinate_id, :integer
    add_column :facilities, :coordinate_id, :integer
    add_column :hubs,       :coordinate_id, :integer

    rescue Exception => e
      nil
  end
end
