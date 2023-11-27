class CreateServiceCategories < ActiveRecord::Migration
  def self.up
    create_table :service_categories do |t|
      t.string :name, :limit => 50
    end
    ServiceCategory::ALL.map { |c| ServiceCategory.find_or_create_by_name(c) }
  end

  def self.down
    drop_table :service_categories
  end
end
