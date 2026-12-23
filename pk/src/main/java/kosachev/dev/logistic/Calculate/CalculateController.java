package kosachev.dev.logistic.Calculate;

import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;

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
            Model model) {

        if (!CalculateService.inputAccepted(party, pallets, days)) {
            model.addAttribute("error", CalculateService.showReject(party, pallets, days, employee));
            model.addAttribute("history", CalculateService.getHistory());
            return "index";
        }

        model.addAttribute("result", CalculateService.showResult(party, pallets, days, employee));
        model.addAttribute("history", CalculateService.getHistory());
        return "index";
    }

    @PostMapping("/clearHistory")
    public String clearHistory() {
        CalculateService.clearHistory();
        return "redirect:/";
    }
}