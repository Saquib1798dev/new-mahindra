class PodZipAsyncRequests extends React.Component {
  constructor(props) {
    super(props);

    this.state = {
      requests: {index : {url: "/uiapi/async_requests/pods_zip_async_requests_index" } },
      tableVars: [             
                  {table_header: "Number", api_field: "id"},
                  {table_header: "Request Type", api_field: "request"},
                  {table_header: "Status", api_field: "humanize_status"},
                  {table_header: "Requested Date", api_field: "created_at_str"},
                  {table_header: "Requested By", api_field: "requester"},
                  {table_header: "POD Zip File" , api_field: "pod_zip_attachment_name", link: "pod_zip_attachment_url"},
                  {table_header: "Remarks", api_field: "remarks"}
                ],
      view: "list"
    }
    setRoute("/async_requests/pods_zip_async_requests_index");

  }
  onActionButtonClick(selectedRequest, action) {
    event.preventDefault();
    if (action == "view_details") {
      this.setState({view: "show", selected_id: selectedRequest.id });
    }
  }

  onBackButtonPressed(e){
    e.preventDefault();
    this.setState({view: "list"});
  }

  goBackToPreviousPage(e)
  {
    e.preventDefault();
    if(this.props.previous_page)
    {
      window.location = this.props.previous_page; //go back to where you came from
    }
    else
    {
      window.location = "/async_requests/pods_zip_async_request_form" ; //go back to list view
      
    }
  }


  render(){
    return (
      <React.Fragment>
      { this.state.view == 'list' ? (
      <AuthProvider>
        <IfAuthorized privileges="can_generate_pods_zip" displayForNotAuthorized={DisplayForNotAuthorizedFullWidth}>
        <React.Fragment>
          <FetchAndRender requests={this.state.requests} >
            {({responses, requestHadError}) => (
              <React.Fragment>
                <PageTitleWithBackButton title={"POD Zip Requests"} showBackButton={true} onBackButtonPressed={(e)=>this.goBackToPreviousPage(e)}/>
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
                    <AsyncRequestsTable tableVars = {this.state.tableVars} async_requests = {responses.index.response} onActionButtonClick={(selectedRequest, action) => this.onActionButtonClick(selectedRequest, action)} />
                  </div>
                )

                }
              </React.Fragment>

            )}
          </FetchAndRender>
        </React.Fragment>
        </IfAuthorized>
      </AuthProvider> ) : (

        <PodZipAsyncRequestShow id={this.state.selected_id} onBackButtonPressed={(e) => this.onBackButtonPressed(e)}/>

      ) }
      </React.Fragment>

    );
  }

}

const AsyncRequestsTable = (props) => {
  return (
    <React.Fragment>
      <SXTable hover striped>
        <AsyncRequestsTableHeader tableVars = {props.tableVars} />
        <AsyncRequestsTableRows tableVars= {props.tableVars} async_requests={props.async_requests} onActionButtonClick={(selectedRequest, action) => props.onActionButtonClick(selectedRequest, action)}/>
      </SXTable>
    </React.Fragment>
  );
}

const AsyncRequestsTableHeader = (props) => {
  return (
    <thead>
      <tr>
        {props.tableVars.map((tableVar) => (<th key={tableVar.table_header} > {tableVar.table_header}</th>))}
      </tr>
    </thead>
  );
}


const AsyncRequestsTableRows = (props) => {
  return (
    <tbody>
      {props.async_requests.map(ar => (
        <AsyncRequestsTableRow key = {ar.async_request.id} async_request = {ar.async_request} tableVars = {props.tableVars} id = {ar.async_request.id} onActionButtonClick={(selectedRequest, action) => props.onActionButtonClick(selectedRequest, action)  } />
      ))}
    </tbody>
  );
}

const AsyncRequestsTableRow = (props) => {
  var Button = ReactBootstrap.Button;
  return (
    <tr>
      {props.tableVars.map(
        tableVar => (
          <td key={tableVar.table_header} >
            {tableVar.table_header == "POD Zip File" ? (<a href={props.async_request[tableVar.link]}> {props.async_request[tableVar.api_field]} </a>):(tableVar.table_header == "Number" ? (<Button variant="link" title = {"Click to see details"} onClick={(id)=>props.onActionButtonClick(props.async_request, "view_details")}>{props.async_request[tableVar.api_field]}</Button> ) : (props.async_request[tableVar.api_field]))}
          </td>
        )
      )}
    </tr>
  );
}