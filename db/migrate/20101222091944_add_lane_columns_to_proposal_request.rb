class AddLaneColumnsToProposalRequest < ActiveRecord::Migration
  def self.up
    add_column :requests , :enroute_location_type, :string , :limit => 30 , :default => Lane::NO_ENROUTE_LOCATION
  end

  def self.down
    remove_column :requests , :enroute_location_type
  end
end
