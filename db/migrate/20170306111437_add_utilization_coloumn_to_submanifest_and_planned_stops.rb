class AddUtilizationColoumnToSubmanifestAndPlannedStops < ActiveRecord::Migration
  def up
  	add_column   :vehicle_utilizations, :chargable_weight_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :sub_manifests, :weight_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :sub_manifests, :volume_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :sub_manifests, :chargable_weight_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :planned_stops, :weight_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :planned_stops, :volume_utilized, :decimal, :precision => 12, :scale => 3
  	add_column   :planned_stops, :chargable_weight_utilized, :decimal, :precision => 12, :scale => 3
  end

  def down
  	remove_column   :vehicle_utilizations, :chargable_weight_utilized
  	remove_column   :sub_manifests, :weight_utilized
  	remove_column   :sub_manifests, :volume_utilized
  	remove_column   :sub_manifests, :chargable_weight_utilized
  	remove_column   :planned_stops, :weight_utilized
  	remove_column   :planned_stops, :volume_utilized
  	remove_column   :planned_stops, :chargable_weight_utilized
  end
end
