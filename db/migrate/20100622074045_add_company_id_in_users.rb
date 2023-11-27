class AddCompanyIdInUsers < ActiveRecord::Migration
  def self.up
    add_column    :users, :company_id, :integer
    User.transaction do
      User.all.each do |user|
        if user.facility.present?
          user.update_attribute(:company_id, user.facility.company_id)
        end
      end
    end
    add_index :users, [:company_id]
  end

  def self.down
    remove_index  :users, [:company_id]
    remove_column :users, :company_id
  end
end
