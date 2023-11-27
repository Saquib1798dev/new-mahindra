class CreateSubscribedServiceCategories < ActiveRecord::Migration
  def self.up
    create_table :subscribed_service_categories do |t|
      t.integer   :service_category_id
      t.integer   :company_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :subscribed_service_categories
  end
end
