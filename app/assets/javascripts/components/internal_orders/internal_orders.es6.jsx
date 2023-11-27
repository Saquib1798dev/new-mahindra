class InternalOrders extends React.Component {
	constructor(props) {
    super(props);
    this.state = {
      customers: this.props.customers, 
      facilities: this.props.facilities, 
      status_list: this.props.status, 
      internal_orders: null,
      number: "",
      customer_id: "",
      invoice_facility_id: "",
      status: "",
      start_date: "",
      end_date: "",
      page: 1,
      is_loading: false,
      reached_bottom: false};
  }

  componentDidMount(){
    $('#heading-filter').click();
    var today = new Date()
    datepicker = new tui.DatePicker.createRangePicker({
        startpicker: {
            input: '#start_date',
            container: '#startpicker-container'
        },
        endpicker: {
            input: '#end_date',
            container: '#endpicker-container'
        },
        selectableRanges: [
            [new Date(today.getFullYear() - 1, today.getMonth(), today.getDate()), new Date(today.getFullYear(), today.getMonth() + 6, today.getDate())]
        ]
    });

    main_self = this;
    event.preventDefault();
    request = {url: "/internal_orders/criteria", method: "GET", id: "internal_order_filter"};
    fetchData = new FetchData(request);
    fetchData.execute()
    .then(response => {
      return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
     })
     .then(response => {
       if(response.ok) {
          main_self.setState(response.body);
          $('#customer_id').trigger("chosen:updated");
          $('#invoice_facility_id').trigger("chosen:updated");
        }else{
          alertify.alert('Criteria Internal Order', response.body.message || 'Unable to fetch data');
       }
     })
     .catch(error => {
       console.log(error);
     });

    main_self.fetchDatas();

    $(window).scroll(function() {
      if((($(window).scrollTop() + $(window).height() + 25) >= $(document).height()) && !main_self.state.reached_bottom && !main_self.state.is_loading) {
        main_self.setState({is_loading: true, reached_bottom: false})
        main_self.fetchDatas();
        main_self.setState({page: main_self.state.page+1})
      }
    });
  }

  handleFilter(){
    form = event.target;
    main_self.setState({page: 1, is_loading: true, reached_bottom: false, number: form.number.value, customer_id: form.customer_id.value == "Select" ? "" : form.customer_id.value, invoice_facility_id: form.invoice_facility_id.value == "Select" ? "" : form.invoice_facility_id.value, start_date: form.start_date.value, end_date: form.end_date.value, status: form.status.value == "Select" ? "" : form.status.value, internal_orders: []}, () => {
      this.fetchDatas();
    });
  }

  fetchDatas(){
    event.preventDefault();
    if(!main_self.state.reached_bottom){
      request = {url: "/internal_orders?page=" + main_self.state.page + "&number=" + main_self.state.number + "&customer_id=" + main_self.state.customer_id + "&invoice_facility_id=" + main_self.state.invoice_facility_id + "&start_date=" + main_self.state.start_date + "&end_date=" + main_self.state.end_date + "&status=" + main_self.state.status, method: "GET", id: "internal_orders_index"};
      fetchData = new FetchData(request);
      fetchData.execute()
      .then(response => {
        return response.json().then(res => ({ body: res, id: response.id, ok: response.ok }))
       })
       .then(response => {
         if(response.ok) {
            internal_orders = (main_self.state.internal_orders || []).concat(response.body.internal_orders)
            internal_orders = internal_orders.filter(function(order, pos){return internal_orders.indexOf(order)== pos; });
            main_self.setState({internal_orders: internal_orders, is_loading: false, page: main_self.state.page + 1, reached_bottom: response.body.internal_orders.length == 0});
            $.unblockUI();
          }else{
            alertify.alert('Internal Orders', response.body.message || 'Unable to internal orders');
            $.unblockUI();
         }
       })
       .catch(error => {
         console.log(error);
         javascript:location.href = window.location.href
       });
    }
  }

  handleChosen(){
  }

	render() {
    return (
      <div> 
      	<h2>Internal Orders</h2>
        <div className="card">
          <div className="card-header">
            <b>Filter</b>
            <a className="collapse d-block pull-right" data-toggle="collapse" href="#collapse-filter" aria-expanded="true" aria-controls="collapse-collapsed" id="heading-filter"><i className="fa fa-chevron-down" title = 'Show Filter'></i></a>
          </div>
          <div id="collapse-filter" className="collapse show" aria-labelledby="heading-filter">
            <div className="card-body">
              <form style={{"width": "100%"}} onSubmit={this.handleFilter.bind(this)}>
                <div className="form-row">
                  <div className="col-md-2 mb-3">
                    <label htmlFor="number">Number</label>
                    <input type="text" className="form-control" id="number" placeholder="Number"/>
                  </div>

                  <div className="col-md-2 mb-3">
                    <label htmlFor="customer_id">Customer</label>
                    <Chosen id="customer_id" items={this.state.customers} onChange={this.handleChosen.bind(this)} width="90%"/>
                  </div>

                  <div className="col-md-2 mb-3">
                    <label htmlFor="invoice_facility_id">Facility</label>
                    <Chosen id="invoice_facility_id" items={this.state.facilities} onChange={this.handleChosen.bind(this)} width="90%"/>
                  </div>

                  <div className="col-md-2 mb-3">
                    <label htmlFor="status">Status</label>
                    <Chosen id="status" items={this.state.status_list} onChange={this.handleChosen.bind(this)} width="90%"/>
                  </div>

                  <div className="col-sm-2 mb-3">
                    <label htmlFor="start_date">Start Date</label>
                    <div className="tui-datepicker-input tui-datetime-input tui-has-focus">
                      <input type="text" className="form-control" id="start_date" placeholder="Start Date"  aria-label="Date"/>                    
                      <span className="tui-ico-date"></span>
                      <div id="startpicker-container" style={{"marginLeft": "-1px"}}></div>
                    </div>
                  </div>

                  <div className="col-sm-2 mb-3">
                    <label htmlFor="end_date">End Date</label>
                    <div className="tui-datepicker-input tui-datetime-input tui-has-focus">
                      <input type="text" className="form-control" id="end_date" placeholder="End Date"  aria-label="Date"/>                    
                      <span className="tui-ico-date"></span>
                      <div id="endpicker-container" style={{"marginLeft": "-1px"}}></div>
                    </div>
                  </div>
                </div>

                <div className="form-row pull-right">
                  <span className="button"><button type='submit'>Submit</button></span>
                </div>
              </form>
            </div>
          </div>
        </div><br/>
        <InternalOrderList internal_orders={this.state.internal_orders} is_loading={this.state.is_loading} reached_bottom={this.state.reached_bottom}/><br/>
      </div>
    );
  }
}

class InternalOrderList extends React.Component {
  constructor(props) {
    super(props);
    this.state = {internal_orders: this.props.internal_orders};
  }

  render() {
    if(this.props.internal_orders == null){
      var orders = (
        <React.Fragment>
          <tr><td colSpan='20'><center><Spinner animation="border" /></center></td></tr>
        </React.Fragment>
      );
    } else {
      var orders = $.map(this.props.internal_orders, function(order, index) {
        return (
          <React.Fragment key={index}>
            <tr>
              <td><a href={"/internal_orders/"+ order.id}>{order.number}</a> &nbsp;
                  {order.hold && <i className="fa fa-lock tipsy_tag" title="On Commercial Hold" alt="On Hold" style={{ color: 'orange'}}/>}
              </td>
              <td>{order.customer}</td>
              <td>{order.start_date}</td>
              <td>{order.end_date}</td>
              <td>{order.invoice_facility}</td>
              <td></td>
            </tr>
          </React.Fragment>
        )
      });
    }
    return (
      <Table hover size="sm" className="internal_orders">
        <thead>
          <tr>
            <th>Number</th>
            <th>Customer Name</th>
            <th>Start Date</th>
            <th>End Date</th>
            <th>Invoice Facility</th>
            <th>Action</th>
          </tr>
        </thead>
        <tbody>{orders}</tbody>
        {this.props.is_loading ? (
          <tfoot>
            <tr><td colSpan='20'><center><h2>Loading </h2><Spinner animation="border" /></center></td></tr>
          </tfoot>
        )
        : this.props.reached_bottom ? 
          (<tfoot>
            <tr><td colSpan='20'><center>End of the List</center></td></tr>
          </tfoot>)
          : (<React.Fragment/>)}
      </Table>
    );
  }
}