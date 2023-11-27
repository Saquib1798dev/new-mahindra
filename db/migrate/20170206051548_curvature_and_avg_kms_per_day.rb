class CurvatureAndAvgKmsPerDay < ActiveRecord::Migration
  def change
    add_column   :companies, :curvature, :float
    add_column   :companies, :default_average_kms_per_day, :float
    add_column   :serviced_truck_categories, :average_kms_per_day, :float
    add_column   :truck_categories, :average_kms_per_day, :float
  end
end
