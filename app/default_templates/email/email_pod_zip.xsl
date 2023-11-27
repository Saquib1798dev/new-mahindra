<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="pod-zip-async-request">
<p>
Hello,<br/><br/>

Please click on the link below to download the pod zip file for the criteria.<br/><br/>
<b>Request Type</b> : <xsl:value-of select="request-type"/><br/>
<b>Service Provider</b> : <xsl:value-of select="service-provider-name"/><br/>
<b>Shipper</b> : <xsl:value-of select="shipper-name"/><br/>
<b>Date Type </b> : <xsl:value-of select="date-type"/><br/>
<b>Start Date </b>: <xsl:value-of select="start-date"/><br/>
<b>End Date</b> : <xsl:value-of select="end-date"/><br/>
<br/>
<xsl:variable name="hyperlink"><xsl:value-of select="pod-url" /></xsl:variable>
<a href="{$hyperlink}"> <xsl:value-of select="pod-url" /></a>

--<br/><br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>