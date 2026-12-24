package kosachev.dev.logistic.Calculate;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.servlet.mvc.support.RedirectAttributes;

import java.util.HashMap;
import java.util.Map;

@Controller
public class CalculateController {

    @GetMapping("/")
    public String index(Model model) {
        model.addAttribute("history", CalculateService.getHistory());
        return "index";
    }

    @PostMapping("/calculate")
    public String calculate(
            @RequestParam(value = "party", required = false) String party,
            @RequestParam(value = "pallets", required = false) String pallets,
            @RequestParam(value = "days", required = false) String days,
            @RequestParam(value = "employee", required = false) String employee,
            RedirectAttributes redirectAttributes) {

        if (!CalculateService.inputAccepted(party, pallets, days)) {
            redirectAttributes.addFlashAttribute("error", CalculateService.showReject(party, pallets, days, employee));
            return "redirect:/";
        }

        redirectAttributes.addFlashAttribute("result", CalculateService.showResult(party, pallets, days, employee));
        return "redirect:/";
    }

    @PostMapping("/clearHistory")
    public String clearHistory() {
        CalculateService.clearHistory();
        return "redirect:/";
    }

    @GetMapping("/transfer")
    public String transfer() {
        return "transfer";
    }

    @GetMapping("/api/data")
    @ResponseBody
    public Map<String, Object> getData() {
        Map<String, Object> map = new HashMap<>();
        map.put("history", CalculateService.getHistory());
        map.put("log", CalculateService.getLogLines());
        return map;
    }
}