# app/workers/create_cost_revenue_for_service_order_bill_worker.rb
class CreateCostRevenueForServiceOrderBillWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(bill_id)
    bill = SuppServiceOrderBill.find_by(id: bill_id)
    return unless bill

    bill.create_cost_revenue_for_service_order_bill
  end
end
