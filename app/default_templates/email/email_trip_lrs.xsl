<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="html"/>
<xsl:template match="eventable">
<p>
Hello,<br/><br/>
<xsl:choose>
	<xsl:when test="attachment-uri != ''">
		<xsl:variable name="hyperlink"><xsl:value-of select="attachment-uri" /></xsl:variable>
		Please click on the link below to download the LR's zip file for the Trip Number:  <xsl:value-of select="number" />[<xsl:value-of select="lr-numbers"/>].<br/>
		<a href="{$hyperlink}"> <xsl:value-of select="attachment-uri" /></a><br/><br/>
	</xsl:when>
	<xsl:otherwise>
		Please find attached LR's for Trip Number <xsl:value-of select="number" />[<xsl:value-of select="lr-numbers"/>].
		<br/><br/>
	</xsl:otherwise>
</xsl:choose>

--<br/>
Powered by www.shipx.in<br/>
</p>
</xsl:template>
</xsl:stylesheet>

