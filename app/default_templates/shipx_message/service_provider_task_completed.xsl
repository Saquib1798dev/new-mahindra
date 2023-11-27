<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="eventable">
Hello,

Task <xsl:value-of select="task-name"/> Completed.

Details of task are as below.

Task ID          : <xsl:value-of select="id"/>
Task Type        : <xsl:value-of select="task-type-name"/>
Task Facility    : <xsl:value-of select="task-facility"/>
Status           : <xsl:value-of select="status"/>
Execution status : <xsl:value-of select="execution-status"/>
Requested By     : <xsl:value-of select="task-requested-by"/>

For more details on the receipt, please check receipt online.
--
Powered by www.shipx.in

</xsl:template>
</xsl:stylesheet>