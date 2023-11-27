class ReprocessableApiRequests extends React.Component {
  constructor(props) {
    super(props);

    this.state = {
      requests: {index : {url: "/uiapi/reprocessable_api_requests" } },
      tableVars: [{table_header: "Id", api_field: "id"},
                  {table_header: "Date", api_field: "created_at_str"},
                  {table_header: "Controller Class", api_field:"controller_class"},
                  {table_header: "Action Name", api_field: "action_name"},
                  {table_header: "Last Response Code", api_field: "last_response_code"},
                  {table_header: "State", api_field: "state"},
                  {table_header: "Actions"}
                  ],
      view: "list",
      searchButtonPressed:false
    }

  }

  onActionButtonClick(selectedRequest, action) {
    event.preventDefault();
    if (action == "process") {
      this.setState({view: "show", selected_id: selectedRequest.id });
    }
  }

  onBackButtonPressed(e){
    e.preventDefault();
    this.setState({view: "list"});
  }

  search(e, searchText) {
    e.preventDefault();
    url = "/uiapi/reprocessable_api_requests/search?q=" + encodeURI(searchText);
    this.setState({requests: {index : { url: url } }, searchButtonPressed: true });
  }
  backButtonPressedFromSearchView(e)
  {
    this.setState({requests: {index: {url: "/uiapi/reprocessable_api_requests"} }, searchButtonPressed:false})
  }


  render(){
  var Row = ReactBootstrap.Row;
  var Col = ReactBootstrap.Col;
    return (
      <React.Fragment>
      { this.state.view == 'list' ? (
      <AuthProvider>
        <IfAuthorized privileges="manage_reprocessable_api_requests" displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
        <React.Fragment>
          <FetchAndRender requests={this.state.requests} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                <Row>
                  <Col>
                    <PageTitle title="Reprocessable API Requests" />
                  </Col>
                  <Col>
                    <SXSearch searched={this.state.searchButtonPressed} onBackButtonPressed= {(e)=>this.backButtonPressedFromSearchView(e)} search = {(e, searchText) => this.search(e, searchText)} />
                  </Col>
                </Row>
                {requestHadError ? (
                  <div>
                  {
                      Object.keys(responses).map(k => (
                      responses[k].error? (<div key={k}>{JSON.stringify(responses[k].error)}</div>) : null
                    ))
                  }
                  </div>
                ) : (
                  <div>
                    <ReprocessableApiRequestsTable tableVars = {this.state.tableVars} reprocessable_api_requests = {responses.index.response} onActionButtonClick={(selectedRequest, action) => this.onActionButtonClick(selectedRequest, action)} />
                  </div>
                )

                }
              </React.Fragment>

            )}
          </FetchAndRender>
        </React.Fragment>
        </IfAuthorized>
      </AuthProvider> ) : (

      <ReprocessableApiRequestShow id={this.state.selected_id} onBackButtonPressed={(e) => this.onBackButtonPressed(e)}/>

      ) }
      </React.Fragment>

    );
  }

}

const ReprocessableApiRequestsTable = (props) => {
  return (
    <React.Fragment>
      <SXTable hover striped>
        <ReprocessableApiRequestsTableHeader tableVars = {props.tableVars} />
        <ReprocessableApiRequestsTableRows tableVars= {props.tableVars} reprocessable_api_requests={props.reprocessable_api_requests} onActionButtonClick={(selectedRequest, action) => props.onActionButtonClick(selectedRequest, action)}/>
      </SXTable>
    </React.Fragment>
  );
}

const ReprocessableApiRequestsTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} > {tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}


const ReprocessableApiRequestsTableRows = (props) => {
  return (
    <tbody>
      {props.reprocessable_api_requests.map(rar => (
        <ReprocessableApiRequestsTableRow key = {rar.reprocessable_api_request.id} reprocessable_api_request = {rar.reprocessable_api_request} tableVars = {props.tableVars} id = {rar.reprocessable_api_request.id} onActionButtonClick={(selectedRequest, action) => props.onActionButtonClick(selectedRequest, action)  } />
      ))}
    </tbody>
  );
}

const ReprocessableApiRequestsTableRow = (props) => {
  return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header} >
            {tableVar.table_header == "Actions" ? (<i className="fa fa-edit fa-fw" title="Process" aria-hidden="true" onClick={(id)=>props.onActionButtonClick(props.reprocessable_api_request, "process")}  id={props.id} />):(props.reprocessable_api_request[tableVar.api_field])}
          </td>
        )
      )}
    </tr>
  );
}
