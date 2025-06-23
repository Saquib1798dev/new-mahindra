# app/controllers/metrics_controller.rb
class MetricsController < ActionController::Base
  def show
    redirect_to "http://localhost:3030"
  end
end
