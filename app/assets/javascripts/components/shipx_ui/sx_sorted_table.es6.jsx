  class SXSortedTable extends React.Component{
    constructor(props) {
    super(props);
    this.state = {
      sort: {
        column: null,
        direction: 'desc',
      },
      tableClassName: this.props.tableClassName,
      items: this.props.items
    }
  }
  onSort (column, sorting_type)  {
   
    const direction = this.state.sort.column ? (this.state.sort.direction === 'asc' ? 'desc' : 'asc') : 'desc';
    const sortedData = this.props.items.sort((a, b) => {
    switch(sorting_type)
    {
      case 'string':
        {
          const nameA = a[column] ? a[column].toUpperCase() : "-"; // ignore upper and lowercase
          const nameB = b[column] ? b[column].toUpperCase() : "-"; // ignore upper and lowercase
          if (nameA < nameB) {
            return -1;
          }
          if (nameA > nameB) {
            return 1;
          }

          // names must be equal
          return 0;
        }
      case 'numeric' :
        {
          return a[column] - b[column];
        }
        
      case 'date':
        {
          
          let nameA = a[column] ? a[column] : 0;
          let nameB = b[column] ? b[column] : 0;
          return new Date(nameA) - new Date(nameB);
        }
        
    }
      
    });
      
    if (direction === 'desc') {
      sortedData.reverse();
    }
    
    this.setState({
      items: sortedData,
      sort: {
        column,
        direction,
      }
    });
    this.props.updateDataOnSort(sortedData);
  }

  setArrow(column) {
    
    let className = "fas fa-sort";
    if (this.state.sort.column === column) {
      className += this.state.sort.direction === "asc" ? "-up" : "-down";
    }  
    return className;
  }
  render()
  {
    
    return(
    <table className={this.state.tableClassName}>
          <thead>
          <tr>
          {
            this.props.columns.map((col)=>
              <th key={Math.random()}>
              {
                col.input_field ? (<input id={col.key} type={col.input_type} defaultChecked={this.props.select_all_checkbox} onClick={(e)=>col.onClick(this)} />)
                    :
                    (
                      col.sortable ? (<span onClick = {(e)=>this.onSort(col.key, col.sorting_type)}>{col.column_name} &nbsp;<i className={this.setArrow(col.key)}/></span>) :(<span>{col.column_name} &nbsp;</span>)
                    )
              }
              </th>       
            )
          }
          </tr>
          </thead>
          <tbody>
            {this.props.body}
          </tbody>
    </table>
    );
  }

}
