<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Hello,

Requested Approval for  <xsl:value-of select="task-name"/> - (<xsl:value-of select="reference"/> ) <xsl:value-of select="id"/> has been created for request <xsl:value-of select="requestable-number"/>.

<xsl:if test="dashboard-url != ''">
Please click on this Link to Approve/Reject -- 
<a> <xsl:value-of select="dashboard-url">
</a>
</xsl:if>

For more details on the Task, please check Task online.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>
