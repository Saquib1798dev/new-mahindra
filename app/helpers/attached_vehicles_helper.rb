# == Schema Information
#
# Table name: attached_vehicles
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  service_receiver_id :integer
#  vehicle_id          :integer
#  contract_id         :integer
#  starts_at           :datetime
#  ends_at             :datetime
#  facility_id         :integer
#  created_at          :datetime
#  updated_at          :datetime
#  driver_id           :integer
#  target_distance     :decimal(12, 3)
#  target_distance_uom :string(255)
#
# Indexes
#
#  index_attached_vehicles_on_vehicle_id  (vehicle_id)
#

module AttachedVehiclesHelper
  def attached_vehicle_order_run_status(av)
    if av.present? && AttachedVehicle.active.where(id: av.id).present?
      avo = av.attached_vehicle_orders.latest
      if avo.present? && avo.invoice.present?
        free, used = avo.free_and_used_kms
        (avo.invoice.billing_dates.map(&:to_s).safe_join_for_html(" to ") +
         content_tag(:em, "(#{'%.2f' % free} free, #{'%.2f' % used} ran)", class: 'small'))
      end
    end
  end

  def attached_vehicle_charges_link(av, is_provided=false)
    edit_priv = is_provided ? :edit_vehicle_order_charges : :edit_procurement_vehicle_order_charges
    if av.attached_vehicle_orders.present? &&
        AttachedVehicle.active.where(id: av.id).present?
      avo = av.attached_vehicle_orders.latest
      if avo.present? && avo.base_charge_line_item.present?
        if has_privilege?(edit_priv) && avo.edit_charge?
          link_to image_tag(currency_symbol(current_user), alt: 'Charges', title: 'Edit Charges', class: 'tipsy_tag'), multi_edit_charges_path(chargeable_params(avo))
        elsif permitted_to?(:view, :charges)
          link_to image_tag(currency_symbol(current_user), alt: 'Charges', title: 'Show Charges', class: 'tipsy_tag'), multi_show_charges_path(chargeable_params(avo))
        end
      end
    end
  end

  def vehicle_number_for_transport_order(transport_order)
    if transport_order.is_a?(Challan)
      transport_order.vehicle_number
    else
      transport_order.procurement_challans.try(:first).try(:vehicle_number)
    end
  end

  def attached_vehicle_orders_link(av)
      if av.attached_vehicle_orders.present? 
        link_to image_tag('vehicle_orders.png', :alt => 'Orders', :title => 'Vehicle Orders', :class => 'tipsy_tag'), attached_vehicle_vehicle_orders_path(attached_vehicle_id: av, type: @type)
      end
  end

  def dynamic_attached_vehicles_link(av)
    if av.name.present? && av.dynamic_attached_vehicles.present?
      link_to image_tag('random.png', :alt => 'Dynamic Vehicles List', :title => 'Dynamic Vehicles List', :class => 'tipsy_tag', size: '18x18'), dynamic_vehicles_attached_vehicle_path(av, type: @type)
    end
  end

  def add_pv_link(form)
    form.fields_for :provided_vehicles, form.object.provided_vehicles.build, :child_index => 'NEW_RECORD' do |pv_form|
      link_to_function '+ add provided vehicle', "$('#provided_vehicles').append('#{escape_javascript(render(partial: '/attached_vehicles/provided_vehicles', locals: { pv_form: pv_form }))}');", id: 'add_pv_button'
    end
  end
end
