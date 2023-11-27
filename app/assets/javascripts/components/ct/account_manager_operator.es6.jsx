class CtAccountOperator extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.requests = window.location.href;

    this.state.request = {url: window.location.href, method:"GET", body: null, id: "u"};
    this.state.data_list = this.props.data_list;
    this.state.shift_group = this.props.shift_group;
    this.state.shift_id = this.props.shift_id;
    this.state.group_id = this.props.group_id;
    this.state.shifts = this.props.shifts;
    this.state.relinquish_path = {url: window.location.href, method:"GET", body: null, id: "logout"};
    this.state.download_path = window.location.href.replace(/(\/(ct)|$).*/, "/ct/tasks?");
    this.state.start_time = this.props.start_time;
    this.state.end_time = this.props.end_time;
  }
  handleGroupSelect(group_id){   
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?shift_group="+ group_id.value+ "&from_react=true");
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        this.setState({data_list: response.body.data_list, shift_group: response.body.shift_group, shift_id: response.body.shift_id, group_id: response.body.group_id});
       } 
     })
     .catch(error => {
       console.log(error);
     });
  };
  handleRelinquish(event, operator){
    request = this.state.relinquish_path;
    request.url = request.url.replace(/(\/(ct)|$).*/, "/ct/logout?operator_id="+event["operator"]["user"].id + "&from_react=true");
    fetchData = new FetchData(request);
    this.setState({isFetching:false})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        javascript:location.href = this.state.request.url
       } 
     })
     .catch(error => {
       console.log(error);
     });
  }
  handleDownload(event, status){
    request = this.state.download_path;
    var params = {group_id: this.state.group_id, shift_id: this.state.shift_id, operator_id: event["operator"]["user"].id, return_url: window.location.href,
                                     start_time:  this.state.start_time, end_time: this.state.end_time, status: status, version: "new"};
    params = HashtoParams(params)
    request = request.concat(params)
    javascript:location.href = request 
  }
  render() {
    return (
      <div>
        <div className="ctSettings threeCol">
          <Chosen id="shift_id" defaultVal={this.state.shift_id} type="shifts" items={this.state.shifts} label={<b>Shift: </b>}
                  onChange={this.handleGroupSelect.bind(this)} className="chosen pull-left"/>
          <OperatorTable className="data zebra" operators={this.state.data_list} handleRelinquish={(e, operator) => window.confirm("Unassign tasks?") && 
                this.handleRelinquish(e, operator)} handleDownload={(e, status) => this.handleDownload(e, status)}/>
        </div>
      </div>
    );
  }
}

class OperatorTable extends React.Component {
  render() {
    handleDownload = this.props.handleDownload.bind(this);
    handleRelinquish = this.props.handleRelinquish.bind(this);
    var product = this.props.operators.map(function(product, index) {
      if (product.operator["user"]["email"].indexOf("") === -1) {
        return;
      }
      return (<OperatorRow key={index} product={product} handleDownload={handleDownload} handleRelinquish={handleRelinquish}/>)
    });
      return (
      <div> 
        <table className={this.props.className}>
          <thead>
           <tr>
              <th>Operator</th>
              <th># Tasks Assigned</th>
              <th># Tasks In-Progress</th>
              <th># Tasks Complete</th>
              <th>% Complete</th>
            </tr>
          </thead>
          <tbody>
            {product}
          </tbody>
        </table>   
      </div>
    );
  }
}

class OperatorRow extends React.Component {
  render() {
    return (
      <tr>
        <td>
         {this.props.product.operator["user"]["name"]}
         {(this.props.product.operator["user"]["logged_in_at"] == null) ? ( <i className="fa fa-exclamation tipsy_tag" alt="Not logged in" title="Not logged in" style={{"color": "orange"}}/>) : null }
        </td>
        <td>
         <a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "assigned")} >{this.props.product.tasks_assigned}&nbsp;</a>
         {(this.props.product.tasks_assigned > 0) ? (<i className="fa fa-share tipsy_tag" alt="Unassign" title="Unassign" onClick={this.props.handleRelinquish.bind(this, this.props.product)} style={{"color": "red", "cursor": "pointer"}}/>) : null  }

        </td>
        <td>
          <a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "in_progress")} >{this.props.product.tasks_in_progress}</a>
        </td>
        <td>
          <a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "completed")} >{this.props.product.tasks_complete}</a>
        </td>
        <td>
          {(this.props.product.complete_percentage*100).toFixed(2) + " %"}
        </td>
      </tr>
    );
  }
}
