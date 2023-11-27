module PickupRequestsHelper
  def add_pickup_request_consignment_content_link(quote_form)
    quote_form.fields_for :consignment_contents, quote_form.object.consignment_contents.build, :child_index => 'NEW_RECORD' do |consignment_form|
      link_to_function '+ add another item', "$('#lr_contents_table').append('#{escape_javascript(render(partial: '/pickup_requests/road_consignment_content', locals: { consignment_form: consignment_form }))}');"
    end
  end
end
