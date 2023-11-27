class AddServiceCategoryIdInServices < ActiveRecord::Migration
  def self.up
    add_column :services, :service_category_id, :integer
    service_category = ServiceCategory.find_by_name(ServiceCategory::TRANSPORTATION)
    if service_category.present?
      Service.all.each do |service|
        service.update_attributes!(:service_category_id => service_category.id)
      end
    end
  end

  def self.down
    remove_column :services, :service_category_id
  end
end
