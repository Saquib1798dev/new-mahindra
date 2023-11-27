class UiConsignmentToConsignment < ActiveRecord::Migration
  def up
    SavedSearch.where(referer: "ui_consignments#index").update_all(referer: "consignments#index")
    SavedSearch.where(referer: "ui_consignments#deliveries").update_all(referer: "consignments#deliveries")
  end

  def down
    SavedSearch.where(referer: "consignments#index").update_all(referer: "ui_consignments#index")
    SavedSearch.where(referer: "consignments#deliveries").update_all(referer: "ui_consignments#deliveries")
  end
end
