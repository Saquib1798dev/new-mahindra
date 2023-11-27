class AddSsoAnakyticsRefsForExtension < ActiveRecord::Migration
  def up
    cc = CategoryCode.where(name: "sso_analytics_refs", reference_1: "Property Extension")
    CategoryCode.create(name: "sso_analytics_refs", category: "Extension Point", reference_1: "Property Extension", reference_2: "company, shipper, service_provider") unless cc.present?
  end

  def down
    cc = CategoryCode.where(name: "sso_analytics_refs", reference_1: "Property Extension")
    CategoryCode.where(name: "sso_analytics_refs", reference_1: "Property Extension").map(&:destroy) if cc.present?
  end
end
