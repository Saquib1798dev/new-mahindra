class ReprocessableApiRequestShow extends React.Component {
  constructor(props) {
    super(props);

    this.state = { 
      requests: {show : {url: "/uiapi/reprocessable_api_requests/".concat(this.props.id) } },
      reprocessable_api_request: {},
      last_params: null,
      reprocess_request:  {url: "/uiapi/reprocessable_api_requests/".concat(this.props.id).concat("/reprocess"), method:"POST" , body: null, id: "reprocess_request"},
      toastMessage: ' '
    }
  }

  processShowResponse(resp, hadError) {
    if (!hadError) {
      this.setState({reprocessable_api_request: resp.show.response.reprocessable_api_request});
      this.setState({last_params: resp.show.response.reprocessable_api_request.last_params});
    }
  }

  on_last_params_change(e) {
    value = e.target.value;
    this.setState({last_params: value});
    this.setState(prevState => ({
      reprocessable_api_request:{
                  ...prevState.reprocessable_api_request,
                  ["last_params"]: value 
                }
    }));

  }

  handleSubmit(e) {
    e.preventDefault();
    this.reprocess();

  }

   handleToastMessage(messageValue){
    this.setState({showToast:true, toastMessage:messageValue});
  }

  onCloseToast(e){
    this.setState({showToast:false, toastMessage:'', apiError:false});
  }


  reprocess() {
    request = this.state.reprocess_request;
    request.body = {params: this.state.last_params}
    fetchData = new FetchData(request);
    let apiError = false;
    this.setState({isFetching:true})
    fetchData.execute() 
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
      })
      .then(response => {
        if(response.ok) {
         // We need to have a success alert here 
         // and change state

        this.setState({showErrors: false, isFetching: false});
        apiError = false;
        this.handleToastMessage("Reprocessed. Status: ".concat(response.body.reprocessable_api_request.state));
        this.setState({reprocessable_api_request: response.body.reprocessable_api_request});
        this.setState({last_params: response.body.reprocessable_api_request.last_params});


        } else {
         // handle error here
         apiError = true;
         this.setState({isFetching:false, showErrors:false});
         //iterating over the messages
         let apiErrorMsg = convert_exception_array_to_string(Object.values(response.body.exception));

         this.handleToastMessage(apiErrorMsg);

         }
       })
       .catch(error => {
         console.log(error);
       });
  }

  render() {
    var Col = ReactBootstrap.Col;
    var Row = ReactBootstrap.Row;

    return (
      <AuthProvider>
        <IfAuthorized privileges="manage_reprocessable_api_requests"  displayForNotAuthorized={DisplayForNotAuthorizedFullWidth} >
        <React.Fragment>
          <FetchAndRender requests={this.state.requests} onMount={(resp, hadError) =>  this.processShowResponse(resp, hadError) } >
            {({responses, requestHadError}) => (
              <React.Fragment>
              <PageTitleWithBackButton title={"Reprocessable API Request: ".concat(this.props.id)} showBackButton={true} onBackButtonPressed={(e)=>this.props.onBackButtonPressed(e)}/>
              {this.state.showToast ? <SXToast message={this.state.toastMessage} show={this.state.showToast} onCloseToast={(e)=>this.onCloseToast(e)}/> : null}
                {requestHadError ? (
                  <div>
                  {   
                      Object.keys(responses).map(k => (
                      responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                    ))
                  }
                  </div>
                ) : (
                  <React.Fragment>
                    <SXFormHorizontal  horizontalValue = "true"  onSubmit={(e)=>this.handleSubmit(e)}>

                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Controller Class" value={this.state.reprocessable_api_request.controller_class} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="Action" value={this.state.reprocessable_api_request.action_name} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="API Time" value={this.state.reprocessable_api_request.created_at_str} />
                        </Col>
                      </Row>
                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Last Response Code" value={this.state.reprocessable_api_request.last_response_code} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="State" value={this.state.reprocessable_api_request.state} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="Reprocesed By" value={this.state.reprocessable_api_request.reprocessed_by_user_name} />
                        </Col>
                      </Row>
                      <Row>
                        <Col sm={10} >
                          <SXMultiLineEdit label="Last Params:" id="last_params" value = {this.state.reprocessable_api_request.last_params} onChange = {(e) => this.on_last_params_change(e)} />
                        </Col>
                      </Row>
                      <Row>
                        <Col sm={10} >
                          <SXMultiLineEdit label="Last Response:" value = {this.state.reprocessable_api_request.last_response} disabled={true} />
                        </Col>
                      </Row>

                    </SXFormHorizontal>
                      
                  </React.Fragment>
                )
                
                }
              </React.Fragment>
            
            )}
          </FetchAndRender>
        </React.Fragment>
        </IfAuthorized>
      </AuthProvider>
    );
  }
}

ReprocessableApiRequestShow.propTypes = {
  id: PropTypes.number.isRequired
}

