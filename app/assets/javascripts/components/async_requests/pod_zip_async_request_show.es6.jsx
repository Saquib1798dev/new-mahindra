class PodZipAsyncRequestShow extends React.Component {
  constructor(props) {
    super(props);

    this.state = { 
      requests: {show : {url: "/uiapi/async_requests/pods_zip_async_request_show/".concat(this.props.id) } },
      
    }
    setRoute("/async_requests/pods_zip_async_request_show/".concat(this.props.id));
  }

  showPodZipRequest(resp, hadError) {
    if (!hadError) {
      this.setState({pod_zip_request: resp.show.response.async_request});

    }
  }
  goBackToPreviousPage(e)
  {
    e.preventDefault();
    window.location = "/async_requests/pods_zip_async_requests_index"
  }

  render() {
    var Col = ReactBootstrap.Col;
    var Row = ReactBootstrap.Row;
    var Card = ReactBootstrap.Card;

    return (
      <AuthProvider>
        <IfAuthorized privileges="can_generate_pods_zip"  displayForNotAuthorized={DisplayForNotAuthorizedFullWidth} >
        <React.Fragment>
          <FetchAndRender requests={this.state.requests} onMount={(resp, hadError) =>  this.showPodZipRequest(resp, hadError) } >
            {({responses, requestHadError}) => (
              <React.Fragment>
              <PageTitleWithBackButton title={"Details "} showBackButton={true} onBackButtonPressed={(e)=>this.goBackToPreviousPage(e)}/>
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
                    <Card>
                      <Card.Header>
                        <Row >
                          <Col sm="4">
                            POD Zip Request:&nbsp;&nbsp;  <b style={{fontSize:'24px'}}> {this.state.pod_zip_request.id} </b>
                          </Col>
        
                        </Row>
                      </Card.Header>
                      <Card.Body>

                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Request Type" value={this.state.pod_zip_request.request} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="Request Status" value={humanize(this.state.pod_zip_request.status)} />
                        </Col>
                        
                      </Row>
                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Shipper" value={this.state.pod_zip_request.shipper_name} />
                        </Col>
                        <Col sm={4}>
                          <SXLabelAndValue label="Service Provider" value={this.state.pod_zip_request.service_provider_name} />
                        </Col>
                      </Row>
                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Date Type" value={humanize(this.state.pod_zip_request.criteria_json.lr.date_type)} />
                        </Col>
                      </Row>
                      <Row className="my-2">
                         <Col sm={4}>
                            <SXLabelAndValue label="Start Date" value={showOnlyDateString(new Date(this.state.pod_zip_request.criteria_json.lr.start_date))} />
                         </Col>
                         <Col sm={4}>
                            <SXLabelAndValue label="End Date" value= {showOnlyDateString(new Date(this.state.pod_zip_request.criteria_json.lr.end_date))} />
                         </Col>
                      </Row>
                      <Row className="my-2">
                        <Col sm={4}>
                          <SXLabelAndValue label="Recipients" value= {this.state.pod_zip_request.criteria_json.emails} />
                        </Col>
                      </Row>
                    </Card.Body>
                    </Card>
                      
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

PodZipAsyncRequestShow.propTypes = {
  id: PropTypes.number.isRequired
}

