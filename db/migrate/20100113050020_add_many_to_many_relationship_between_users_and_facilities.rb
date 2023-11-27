class AddManyToManyRelationshipBetweenUsersAndFacilities < ActiveRecord::Migration
  def self.up
    add_column :facilities, :primary_user_id, :integer
    # add_column :users, :primary_facility_id, :integer

    create_table :facilities_users, :id => false do |t|
      t.references :facility
      t.references :user
      t.timestamps
    end

    system("ruby #{Rails.root.to_s}/lib/data_migration/add_primary_user_in_facility.rb")
    system("ruby #{Rails.root.to_s}/lib/data_migration/add_many_to_many_relationship_between_facilities_and_users.rb")

    rescue Exception => e
    begin
      puts e.message
      puts e.backtrace.inspect
      self.down
      raise e
    end
  end

  def self.down
    drop_table :facilities_users
    remove_column :facilities, :primary_user_id
    # remove_column :users, :primary_facility_id
    rescue Exception => e
      nil
  end
end
