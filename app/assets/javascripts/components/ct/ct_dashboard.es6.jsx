class CtDashboard extends React.Component {

  constructor(props) {
    super(props);
    this.state = {};
    this.state.date = this.props.date;
    this.state.request = {url: window.location.href, method:"GET", body: null, id: "u"};
    this.state.data_list = this.props.data_list;
    this.state.shift = this.props.shift;
    this.state.start_time = this.props.start_time;
    this.state.end_time = this.props.end_time;
    this.state.shift_id = this.props.shift_id;
    this.state.shifts = this.props.shifts;
    this.state.user = this.props.user;
    this.state.download_path = window.location.href.replace(/(\/(ct)|$).*/, "/ct/tasks?");
    this.state.group_list = {};
    this.state.show_group = false;
    this.state.group_text = "";
  }
  handleGroupSelect(shift_id){   
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?shift_id="+ shift_id.value+ "&date=" + this.state.date + "&from_react=true");
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        this.setState({data_list: response.body.data_list, shift_id: response.body.shift_id, date: response.body.date, start_time: response.body.start_time, end_time: response.body.end_time });
       } 
     })
     .catch(error => {
       console.log(error);
     });
  };
  handledateChanged(date){
    date = date.target
    request = this.state.request;
    request.url = request.url.replace(/(\?|#|$).*/, "?shift_id="+this.state.shift_id+ "&date=" + date.value + "&from_react=true");
    fetchData = new FetchData(request);
    this.setState({isFetching:true})
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
        this.setState({data_list: response.body.data_list, shift_id: response.body.shift_id, date: response.body.date, start_time: response.body.start_time, end_time: response.body.end_time });
       }
     })
     .catch(error => {
       console.log(error);
     });
  }
  handleDownload(event, status){
    request = this.state.download_path;
    var params = {group_id: event["group"]["group"].id, shift_id: this.state.shift_id, customer_id: event["customer_id"],
                                     start_time:  this.state.start_time, end_time: this.state.end_time, status: status, version: "new"};
    params = HashtoParams(params)
    request = request.concat(params)
    javascript:location.href = request 
  }
  handleGroup(event, status){
    this.setState({show_group: true})
    this.setState({group_list: event["group_list"]})
    this.setState({group_text: status.target.textContent})
  }
  handleWorkAllocation(){
    if(this.state.user == "supervisor"){
      javascript:location.href = window.location.href.replace(/(\/ct).*/, "/ct/supervisor_work_allocation")
    }else if(this.state.user == "ct_account_manager"){
      javascript:location.href = window.location.href.replace(/(\/ct).*/, "/ct/account_manager_work_allocation")
    }
  }
  handleWorkReAllocation(){
    if(this.state.user == "supervisor"){
      javascript:location.href = window.location.href.replace(/(\/ct).*/, "/ct/supervisor_work_reallocation")
    }else if(this.state.user == "ct_account_manager"){
      javascript:location.href = window.location.href.replace(/(\/ct).*/, "/ct/account_manager_work_reallocation")
    }
  }
  render() {
    return (
      <div>
        <table className="invisible_table" style={{width: "100%"}}>
        <tbody>
        <tr>
          <td>
          <Chosen id="shift_id" defaultVal={this.state.shift_id} type="shifts" items={this.state.shifts} label={<b>Shift: </b>} width="180px"
                  onChange={this.handleGroupSelect.bind(this)} className="chosen pull-left"/>
          </td>
          <td >
          <DatePicker width="40%" endAt={new Date().toString()} onChange={this.handledateChanged.bind(this)} defaultVal={this.state.date} label={<b>Date: </b>}/>
          </td>
          <td className="pull-right">
          { (this.state.user != "ct_head") ? (
            <span>
            <SXButton submitName="Work Allocation" onClick={this.handleWorkAllocation.bind(this)}/> &nbsp; 
            <SXButton submitName="Re-Allocation" onClick={this.handleWorkReAllocation.bind(this)}/> 
            </span>) :
              null
          }
          <br/></td>
        </tr></tbody></table>
          <DashboardTable className="data zebra" operators={this.state.data_list} user={this.state.user} 
            handleDownload={(e, status) => this.handleDownload(e, status)} handleGroup={(e, status) => this.handleGroup(e, status)}/>
          <br/>
          {this.state.show_group ? 
            (<div> <h3>{this.state.group_text}</h3>
            <DashboardTable className="data zebra" operators={this.state.group_list} user="ct_account_manager" no_link={true}
            handleDownload={(e, status) => this.handleDownload(e, status)} handleGroup={(e, status) => this.handleGroup(e, status)}/></div>
            ) : null}
      </div>
    );
  }
}

class DashboardTable extends React.Component {
  render() {
    var user= this.props.user;
    handleDownload = this.props.handleDownload.bind(this);
    handleGroup = this.props.handleGroup.bind(this);
    var no_link = this.props.no_link
    var product = []
    if (this.props.operators["shift"] != undefined) {
      product = this.props.operators.map(function(product, index) {
        if (product.group_name.indexOf("") === -1) {
          return;
        }
        return (<DashboardRow key={index} product={product} user={user} handleDownload={handleDownload} handleGroup={handleGroup} no_link={no_link}/>)
      }); 
    }
      return (
      <div> 
        <table className={this.props.className}>
          <thead>
            <tr>
              {this.props.user == "ct_account_manager" ? (<th>Customer</th>) : (<th>Group</th>)}
              {this.props.user == "ct_head" ? (<th>Supervisor</th>) : null}
              {this.props.user != "ct_account_manager" ? (<th>Account Manager</th>) : null }
              <th># of Operators</th>
              <th># of Tasks</th>
              <th># Tasks worked on</th>
              <th># Tasks Remaining</th>
              <th># Aging Tasks </th>
              {this.props.user != "ct_head" ? (<th># Tasks Unassigned</th>) : null }
              <th>% Tasks Remaining</th>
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

class DashboardRow extends React.Component {
  render() {
    return (
      <tr>
        <td>
          { this.props.user == "ct_account_manager" ? 
          (<span> {this.props.product.customer_name}</span>) : 
          ( this.props.user == "supervisor" ?
            (<a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleGroup.bind(this, this.props.product)}> {this.props.product.group_name}</a>) :
            this.props.product.group_name
          ) }
        </td>
        {this.props.user == "ct_head" ?
        (<td>
          {this.props.product.supervisor_name}
        </td>) : null}
         {this.props.user != "ct_account_manager" ? 
         (<td>
          {this.props.product.account_manager_name}
        </td>) : null }
        <td>
          {this.props.product.operators_count}
        </td>
        <td>
        { this.props.no_link ? this.props.product.all_count : 
         (<a href="#" style={{ color: '#B4593D'}} onClick={this.props.handleDownload.bind(this, this.props.product, "")}>
         {this.props.product.all_count} </a>)}
        </td>
        <td>
        { this.props.no_link ? this.props.product.completed_count : 
        (<a href="#" style={{ color: '#B4593D'}} onClick={this.props.handleDownload.bind(this, this.props.product, "completed")}>
         {this.props.product.completed_count}</a>)}
        </td>
        <td>
        { this.props.no_link ? this.props.product.remaining_count : 
          (<a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "remaining")}> 
          {this.props.product.remaining_count} </a>) }
        </td>
        <td>
        { this.props.no_link ? this.props.product.assigned_remaining_count : 
          (<a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "assigned_remaining")}> 
          {this.props.product.assigned_remaining_count} </a>) }
        </td>
        { this.props.user != "ct_head" ? (
          <td>
          { this.props.no_link ? this.props.product.unassigned_count : 
          (<a href="#" style={{ color: '#B4593D' }} onClick={this.props.handleDownload.bind(this, this.props.product, "unassigned")}>
          {this.props.product.unassigned_count}</a>)}
          </td>
          ) : null }
          <td>
          {this.props.product.perc_remaining.toFixed(2) +" %" }
          </td>
      </tr>
    );
  }
}
