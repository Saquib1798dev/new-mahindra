class AddIdToFacilitiesUsers < ActiveRecord::Migration
  def self.up
    drop_table :facilities_users
    create_table :facilities_users do |t|
      t.references :facility
      t.references :user
      t.timestamps
    end
    begin
      User.all.each do |u| 
        FacilitiesUser.new(:user_id=>u.id, :facility_id=>u.facility_id).save unless (u.facility_id.nil?) 
      end
    rescue Exception => e 
      self.down 
      raise e 
    end
  end

  def self.down
    remove_column :facilities_users, :id
  end
end
