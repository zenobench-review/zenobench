(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 82)
         (= (citythreat city2) 966)
         (= (citythreat city3) 135)
         (= (citythreat city4) 312)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 3873)
         (route city0 city1)
         (= (timeTerre city1 city0) 3873)
         (route city1 city0)
         (= (timeTerre city5 city1) 1873)
         (route city5 city1)
         (= (timeTerre city1 city5) 1873)
         (route city1 city5)
         (= (timeTerre city1 city2) 701)
         (route city1 city2)
         (= (timeTerre city1 city3) 221)
         (route city1 city3)
         (= (timeTerre city1 city4) 614)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 3818)
         (route city0 city2)
         (= (timeTerre city2 city0) 3818)
         (route city2 city0)
         (= (timeTerre city5 city2) 1873)
         (route city5 city2)
         (= (timeTerre city2 city5) 1873)
         (route city2 city5)
         (= (timeTerre city2 city1) 701)
         (route city2 city1)
         (= (timeTerre city2 city3) 576)
         (route city2 city3)
         (= (timeTerre city2 city4) 1308)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 3688)
         (route city0 city3)
         (= (timeTerre city3 city0) 3688)
         (route city3 city0)
         (= (timeTerre city5 city3) 1689)
         (route city5 city3)
         (= (timeTerre city3 city5) 1689)
         (route city3 city5)
         (= (timeTerre city3 city1) 221)
         (route city3 city1)
         (= (timeTerre city3 city2) 576)
         (route city3 city2)
         (= (timeTerre city3 city4) 752)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 3906)
         (route city0 city4)
         (= (timeTerre city4 city0) 3906)
         (route city4 city0)
         (= (timeTerre city5 city4) 1968)
         (route city5 city4)
         (= (timeTerre city4 city5) 1968)
         (route city4 city5)
         (= (timeTerre city4 city1) 614)
         (route city4 city1)
         (= (timeTerre city4 city2) 1308)
         (route city4 city2)
         (= (timeTerre city4 city3) 752)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at plane1 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 3873 3818 3688 3906 
; Durations (C_G side) : 
; 1873 1873 1689 1968 
; Costs : 
; 82 966 135 312 
; Central flights : 
; 0 701 221 614 
; 701 0 576 1308 
; 221 576 0 752 
; 614 1308 752 0 