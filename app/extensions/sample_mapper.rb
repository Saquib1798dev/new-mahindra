class SampleMapper
  def sample_request_mapper(params_obj)
    obj = params_obj[:params] #You also get params_obj[:original_params]. You can use it to get something but can not change that. Please.
    raise "Mapper didn't get params what it was hoping for" unless obj.present?
    obj[:test1] = "test1"
  end

  def sample_request_mapper2(params_obj)
    obj = params_obj[:params]
    raise "Mapper didn't get params what it was hoping for" unless obj.present?
    obj[:test2] = "test2"
  end


  def sample_response_mapper_json(response_body_obj)
    # response_body_obj will have two keys - response_body and original_response_body. Both of them are string and copy of
    # response.body. Please make change to value of response_body as you wish.
    response_body = response_body_obj[:response_body]
    res = JSON.parse(response_body)
    res["test5"] = "test5"
    response_body_obj[:response_body] = res.to_json
  end

  def sample_response_mapper_json2(response_body_obj)
    response_body = response_body_obj[:response_body]
    res = JSON.parse(response_body)
    res["test6"] = "test6"
    response_body_obj[:response_body] = res.to_json
  end
end
